#!/usr/bin/env node
// bloop · cli/bloop.mjs
//
// The npm installer. It sets bloop up for one project, the one it runs in, and
// never touches ~/.claude. The plugin itself still loads from the GitHub
// marketplace: this package only writes the project's files.
//
// Node built-ins only, so npx has nothing to install.

import { existsSync, mkdirSync, readdirSync, readFileSync, realpathSync, rmSync, writeFileSync } from 'node:fs';
import { execFileSync, spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { emitKeypressEvents } from 'node:readline';
import { isDeepStrictEqual } from 'node:util';
import { deleteMember, parse, setMember } from './json-edit.mjs';

const HERE = dirname(fileURLToPath(import.meta.url));
const PKG = JSON.parse(readFileSync(join(HERE, '..', 'package.json'), 'utf8'));
const NPX = `npx ${PKG.name}`;

const PLUGIN_ID = 'bloop@bloop';
const MARKETPLACE = 'bloop';
const MARKETPLACE_ENTRY = { source: { source: 'github', repo: 'groovycorp/bloop' }, autoUpdate: true };
const SETTINGS = '.claude/settings.json';
const CONFIG = '.bloop/config.json';
// The lines bin/doctor, bin/work and /bloop:sign expect in .gitignore
const IGNORE = ['.worktrees/', '.bloop/board/', '.bloop/serve/', '.bloop/grants.tsv'];

const MODES = [
  { name: 'lite', line: 'bloop builds to the end on its own. You only look at the architecture' },
  { name: 'standard', line: 'You sign once per issue. High-risk work waits for you before it merges' },
  { name: 'strict', line: 'You sign every step. For money and auth' },
];
const RECOMMENDED = 'standard';

const HELP = `bloop ${PKG.version} · sets up bloop for this project only

Usage
  ${NPX} <command> [options]

Commands
  init [--mode lite|standard|strict] [--yes]
                   enable bloop in this project's .claude/settings.json, write
                   the mode to .bloop/config.json and add bloop's .gitignore lines.
                   Asks for the mode unless --mode names it. --yes takes the
                   recommended mode, standard, or keeps the one already set
  mode [lite|standard|strict]
                   print the mode, or set it and print what changes. Typed in
                   your own terminal, it is your choice, so no /bloop:sign is needed.
                   Every /bloop:auto run follows it. There is no command per mode:
                   to build without approvals, set lite, then /bloop:auto --all
  doctor           check this project's setup without the network. Runs the
                   installed plugin's bin/doctor --offline when there is one
  remove [--purge] [--yes]
                   take bloop's keys out of .claude/settings.json. .bloop/ stays
                   unless --purge, which asks first unless --yes
  help             this text

Options
  -h, --help       this text
  -v, --version    the version

Environment
  BLOOP_PLUGIN_ROOT   a bloop checkout for doctor to run, instead of the installed one
  BLOOP_CLAUDE        the claude command to ask for installs. Default: claude

Only this folder is written. ~/.claude is never touched.
`;

class Exit extends Error {
  constructor(code, message) { super(message); this.code = code; }
}
const usage = (message) => new Exit(64, `${message}\n\n${HELP}`);

// --- the project --------------------------------------------------------------

function projectRoot() {
  try {
    return execFileSync('git', ['rev-parse', '--show-toplevel'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'] }).trim();
  } catch {
    return process.cwd();
  }
}

// A JSON file as its text and its value, or null when it does not exist
function readJson(root, rel) {
  const file = join(root, rel);
  if (!existsSync(file)) return null;
  const text = readFileSync(file, 'utf8');
  try {
    parse(text);
    return { text, value: JSON.parse(text) };
  } catch (e) {
    throw new Exit(1, `bloop: ${rel} is not valid JSON (${e.message}). Fix it by hand, then run this again. Nothing was written`);
  }
}

function writeText(root, rel, text) {
  mkdirSync(dirname(join(root, rel)), { recursive: true });
  writeFileSync(join(root, rel), text);
}

const isObject = (v) => v !== null && typeof v === 'object' && !Array.isArray(v);

// Only a person picks the mode. Claude Code sets CLAUDECODE in the shell it runs
// commands in, so an agent's call stops here
function personOnly(what) {
  if (process.env.CLAUDECODE) {
    throw new Exit(1, `bloop: ${what} is a person's choice, and this runs inside Claude Code. Run it from your own terminal`);
  }
}

// How bin/mode reads the mode: the top-level key, then the older loop keys
function readMode(config) {
  const v = config?.value;
  if (!isObject(v)) return { mode: 'strict', from: 'default' };
  if (v.mode !== undefined) {
    return MODES.some((m) => m.name === v.mode) ? { mode: v.mode, from: 'mode' } : { mode: 'strict', from: 'invalid', was: v.mode };
  }
  const loop = isObject(v.loop) ? v.loop : {};
  if (loop.mode === 'brainrot') return { mode: 'lite', from: 'loop.mode', was: loop.mode };
  if (typeof loop.trustLevel === 'string') {
    const std = ['trusted', 'autonomous', 'merge-then-review'].includes(loop.trustLevel);
    return { mode: std ? 'standard' : 'strict', from: 'loop.trustLevel', was: loop.trustLevel };
  }
  return { mode: 'strict', from: 'default' };
}

// --- asking ---------------------------------------------------------------------

const interactive = () => Boolean(process.stdin.isTTY && process.stdout.isTTY);

// An arrow-key menu, one line under each option. Enter picks, a digit picks that row
function select(question, options, start) {
  return new Promise((resolve, reject) => {
    const out = process.stdout;
    const width = Math.max(...options.map((o) => o.label.length));
    let at = start;
    let drawn = 0;
    const draw = () => {
      if (drawn) out.write(`\x1b[${drawn}A\x1b[J`);
      const lines = [`? ${question}`, ...options.map((o, i) => `${i === at ? '❯' : ' '} ${o.label.padEnd(width)}  ${o.hint}`)];
      out.write(lines.join('\n') + '\n');
      drawn = lines.length;
    };
    const onEnd = () => done(new Exit(1, 'bloop: the input closed before a mode was picked, so nothing was written'));
    const done = (err, value) => {
      process.stdin.off('keypress', onKey);
      process.stdin.off('end', onEnd);
      process.stdin.setRawMode(false);
      process.stdin.pause();
      if (err) return reject(err);
      out.write(`\x1b[${drawn}A\x1b[J? ${question} · ${options[value].label}\n`);
      resolve(value);
    };
    const onKey = (str, key = {}) => {
      if (key.ctrl && key.name === 'c') return done(new Exit(130, 'bloop: stopped, nothing was written'));
      if (key.name === 'up' || key.name === 'k') at = (at + options.length - 1) % options.length;
      else if (key.name === 'down' || key.name === 'j') at = (at + 1) % options.length;
      else if (key.name === 'return' || key.name === 'enter') return done(null, at);
      else if (/^[1-9]$/.test(str ?? '') && Number(str) <= options.length) return done(null, Number(str) - 1);
      else return;
      draw();
    };
    emitKeypressEvents(process.stdin);
    process.stdin.setRawMode(true);
    process.stdin.resume();
    process.stdin.on('keypress', onKey);
    process.stdin.once('end', onEnd);
    draw();
  });
}

function confirm(question) {
  return new Promise((resolve) => {
    process.stdout.write(`? ${question} [y/N] `);
    process.stdin.setEncoding('utf8');
    process.stdin.resume();
    const answer = (d) => {
      process.stdin.off('end', answer);
      process.stdin.pause();
      resolve(/^y(es)?$/i.test(String(d ?? '').trim()));
    };
    process.stdin.once('data', answer);
    process.stdin.once('end', answer);
  });
}

async function askMode(current) {
  const options = MODES.map((m) => ({
    label: m.name,
    hint: m.line + (m.name === RECOMMENDED ? ' ← recommended' : '') + (m.name === current ? ' · current' : ''),
  }));
  const start = MODES.findIndex((m) => m.name === (current ?? RECOMMENDED));
  return MODES[await select('Pick the mode for this project', options, start)].name;
}

function parseFlags(args, spec) {
  const flags = {};
  for (let i = 0; i < args.length; i++) {
    const a = args[i];
    const [name, inline] = a.startsWith('--') ? a.slice(2).split(/=(.*)/s) : [null];
    if (name === null || !(name in spec)) throw usage(`bloop: unknown argument "${a}"`);
    if (spec[name] === 'value') {
      const v = inline ?? args[++i];
      if (v === undefined) throw usage(`bloop: --${name} needs a value`);
      flags[name] = v;
    } else {
      flags[name] = true;
    }
  }
  return flags;
}

function checkModeName(name) {
  if (!MODES.some((m) => m.name === name)) throw usage(`bloop: "${name}" is not a mode. Pick lite, standard or strict`);
}

// --- init -----------------------------------------------------------------------

// Adds bloop's two keys to the project's settings. Every other key stays as written
function mergeSettings(settings) {
  const notes = [];
  if (!settings) {
    const text = JSON.stringify({ enabledPlugins: { [PLUGIN_ID]: true }, extraKnownMarketplaces: { [MARKETPLACE]: MARKETPLACE_ENTRY } }, null, 2) + '\n';
    return { text, status: 'created', notes: [`enabledPlugins "${PLUGIN_ID}": true`, `extraKnownMarketplaces "${MARKETPLACE}": github groovycorp/bloop`] };
  }
  let { text } = settings;
  const v = settings.value;
  if (!isObject(v)) throw new Exit(1, `bloop: ${SETTINGS} is not a JSON object. Nothing was written`);
  for (const key of ['enabledPlugins', 'extraKnownMarketplaces']) {
    if (v[key] !== undefined && !isObject(v[key])) throw new Exit(1, `bloop: "${key}" in ${SETTINGS} is not an object. Fix it by hand, then run this again. Nothing was written`);
  }
  if (!v.enabledPlugins) {
    text = setMember(text, [], 'enabledPlugins', { [PLUGIN_ID]: true });
    notes.push(`enabledPlugins "${PLUGIN_ID}": true`);
  } else if (v.enabledPlugins[PLUGIN_ID] !== true) {
    const was = v.enabledPlugins[PLUGIN_ID];
    text = setMember(text, ['enabledPlugins'], PLUGIN_ID, true);
    notes.push(`enabledPlugins "${PLUGIN_ID}": true${was === undefined ? '' : `, was ${JSON.stringify(was)}`}`);
  }
  if (!v.extraKnownMarketplaces) {
    text = setMember(text, [], 'extraKnownMarketplaces', { [MARKETPLACE]: MARKETPLACE_ENTRY });
    notes.push(`extraKnownMarketplaces "${MARKETPLACE}": github groovycorp/bloop`);
  } else if (v.extraKnownMarketplaces[MARKETPLACE] === undefined) {
    text = setMember(text, ['extraKnownMarketplaces'], MARKETPLACE, MARKETPLACE_ENTRY);
    notes.push(`extraKnownMarketplaces "${MARKETPLACE}": github groovycorp/bloop`);
  } else if (!isDeepStrictEqual(v.extraKnownMarketplaces[MARKETPLACE], MARKETPLACE_ENTRY)) {
    notes.push(`kept the "${MARKETPLACE}" marketplace already declared: ${JSON.stringify(v.extraKnownMarketplaces[MARKETPLACE].source ?? v.extraKnownMarketplaces[MARKETPLACE])}`);
  }
  return { text, status: text === settings.text ? 'unchanged' : 'updated', notes };
}

// Puts "mode" first in the config. Every other key stays as written
function mergeConfig(config, mode) {
  if (!config) return { text: JSON.stringify({ mode }, null, 2) + '\n', status: 'created', notes: [`"mode": "${mode}"`] };
  if (!isObject(config.value)) throw new Exit(1, `bloop: ${CONFIG} is not a JSON object. Nothing was written`);
  const was = config.value.mode;
  if (was === mode) return { text: config.text, status: 'unchanged', notes: [`"mode": "${mode}"`] };
  const text = setMember(config.text, [], 'mode', mode, { first: true });
  return { text, status: 'updated', notes: [`"mode": "${mode}"${was === undefined ? '' : `, was ${JSON.stringify(was)}`}`] };
}

function mergeIgnore(root) {
  const file = join(root, '.gitignore');
  const text = existsSync(file) ? readFileSync(file, 'utf8') : null;
  const have = new Set((text ?? '').split(/\r?\n/).map((l) => l.trim()));
  const add = IGNORE.filter((l) => !have.has(l) && !have.has(l.replace(/\/$/, '')));
  if (!add.length) return { text, status: 'unchanged', notes: [] };
  let lead = '';
  if (text) lead = text.endsWith('\n') ? '\n' : '\n\n';
  return {
    text: (text ?? '') + lead + '# bloop\n' + add.join('\n') + '\n',
    status: text === null ? 'created' : 'updated',
    notes: [`added ${add.join(' ')}`],
  };
}

async function init(args) {
  const flags = parseFlags(args, { mode: 'value', yes: 'flag' });
  if (flags.mode !== undefined) checkModeName(flags.mode);
  personOnly('Picking the mode');
  const root = projectRoot();
  const settings = readJson(root, SETTINGS);
  const config = readJson(root, CONFIG);
  const current = readMode(config);
  const set = current.from === 'mode' ? current.mode : undefined;

  let mode;
  let kept = false;
  if (flags.mode) {
    mode = flags.mode;
  } else if (flags.yes) {
    mode = set ?? RECOMMENDED;
    kept = Boolean(set);
  } else if (interactive()) {
    mode = await askMode(set);
  } else {
    throw new Exit(64, 'bloop: there is no terminal to ask which mode. Pass --mode lite, standard or strict, or --yes for standard. Nothing was written');
  }

  const s = mergeSettings(settings);
  const c = mergeConfig(config, mode);
  const g = mergeIgnore(root);
  if (s.status !== 'unchanged') writeText(root, SETTINGS, s.text);
  if (c.status !== 'unchanged') writeText(root, CONFIG, c.text);
  if (g.status !== 'unchanged') writeText(root, '.gitignore', g.text);

  const row = (file, r) => `  ${file.padEnd(23)} ${r.status}${r.notes.length ? ' · ' + r.notes.join(' · ') : ''}`;
  const lines = [`bloop init · ${root} · mode ${mode}${kept ? ', already set' : ''}`, '', row(SETTINGS, s), row(CONFIG, c), row('.gitignore', g), ''];
  if (current.from === 'loop.trustLevel' || current.from === 'loop.mode') {
    lines.push(`${CONFIG} still has ${current.from} "${current.was}". The top-level "mode" wins now, and bin/doctor --fix takes the old key out.`, '');
  }
  lines.push('Nothing outside this folder was written. ~/.claude was not touched.', '', ...nextSteps());
  process.stdout.write(lines.join('\n') + '\n');
  return 0;
}

// init never runs claude: even a read can write claude's own files under ~/.claude
function nextSteps() {
  const steps = [
    'Commit .claude/settings.json, .bloop/config.json and .gitignore, so everyone who clones gets the same setup',
    'Open Claude Code here and trust the folder. Claude Code then adds the bloop marketplace named in .claude/settings.json',
    `In a terminal here, install the plugin for this project, then run /reload-plugins in the session:\n       claude plugin install ${PLUGIN_ID} --scope project\n     Everyone who clones runs this once. ${NPX} doctor says whether this machine has it already`,
    'Run /bloop:init',
  ];
  return ['Next', ...steps.map((s, i) => `  ${i + 1}. ${s}`)];
}

// --- the installed plugin ---------------------------------------------------------

const claudeBin = () => process.env.BLOOP_CLAUDE || 'claude';

// bloop's installs as `claude plugin list --json` reports them, or null when
// claude is missing or did not answer. Reads only
function installs() {
  let out;
  try {
    out = execFileSync(claudeBin(), ['plugin', 'list', '--json'], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'ignore'], timeout: 30000 });
  } catch {
    return null;
  }
  try {
    const list = JSON.parse(out);
    return Array.isArray(list) ? list.filter((p) => p && p.id === PLUGIN_ID) : null;
  } catch {
    return null;
  }
}

const real = (p) => { try { return realpathSync(p); } catch { return p; } };

// The install that loads in root: one for this project wins over the user's
function installFor(root, list) {
  if (!list) return null;
  const here = real(root);
  return list.find((p) => (p.scope === 'project' || p.scope === 'local') && p.projectPath && real(p.projectPath) === here)
    ?? list.find((p) => p.scope === 'user')
    ?? null;
}

// --- mode -----------------------------------------------------------------------

// Who answers each question that one mode answers and another leaves to a person.
// The first column is the question as the table "What each mode answers" in
// references/modes.md words it, and tests/cli-mode.test.sh keeps them in step
const ANSWERS = [
  ['Is this restate right?', { lite: 'bloop says yes', standard: 'not asked, the brief carries it', strict: 'you' }],
  ['Approve this plan?', { lite: 'bloop says yes', standard: 'you, once per issue, on brief.md with /bloop:sign <id> go', strict: 'you, for every plan' }],
  ['A starred product decision in `## Assumptions`', { lite: 'asked before the work starts', standard: 'you, in the brief', strict: 'you' }],
  ['A menu with `← recommended`', { lite: 'the recommended option', standard: 'the recommended option', strict: 'you' }],
  ['Merge, `RISK: low` or `medium`', { lite: 'bloop merges when the gate and the lenses pass', standard: 'bloop merges when every condition in deliver holds', strict: 'you, with /bloop:sign <id> merge' }],
  ['Merge, `RISK: high`', { lite: 'bloop merges, with a notice', standard: 'you, with /bloop:sign <id> merge', strict: 'you, with /bloop:sign <id> merge' }],
  ['The approver says `ESCALATE`', { lite: 'no approver runs', standard: 'you', strict: 'you' }],
  ['A protected path has to change', { lite: 'bloop grants it, with a notice', standard: "the brief's signature, for the paths it lists", strict: 'you, for each path' }],
  ['Review', { lite: 'reviewer-code, plus reviewer-security when it touches security. No approver', standard: 'every lens the plan routes, then the approver', strict: 'every lens the plan routes, then the approver' }],
];
const LOOP = {
  maxRounds: { lite: 5, standard: 3, strict: 3 },
  autoBudget: { lite: 'no cap', standard: 12, strict: 12 },
  concurrency: { lite: 1, standard: 2, strict: 2 },
};

function changes(from, to, config) {
  const lines = [];
  for (const [question, who] of ANSWERS) {
    if (who[from] === who[to]) continue;
    lines.push(`  ${question.replace(/`/g, '')}`, `    was  ${who[from]}`, `    now  ${who[to]}`);
  }
  const loop = isObject(config?.loop) ? config.loop : {};
  for (const [key, by] of Object.entries(LOOP)) {
    if (by[from] === by[to]) continue;
    if (loop[key] !== undefined) lines.push(`  loop.${key} stays ${JSON.stringify(loop[key])}, the number written in the config`);
    else lines.push(`  loop.${key} ${by[from]} → ${by[to]}`);
  }
  return lines;
}

async function mode(args) {
  const names = args.filter((a) => !a.startsWith('-'));
  if (names.length > 1 || names.length !== args.length) throw usage('bloop: mode takes one name, lite, standard or strict, or nothing');
  const root = projectRoot();
  const config = readJson(root, CONFIG);
  const current = readMode(config);
  const older = current.from === 'loop.mode' || current.from === 'loop.trustLevel';
  const why = {
    default: `${config ? `${CONFIG} has no "mode"` : `there is no ${CONFIG}`}, so bloop reads it as strict`,
    invalid: `"mode" in ${CONFIG} is ${JSON.stringify(current.was)}, not lite, standard or strict, so bloop reads it as strict`,
    'loop.mode': `bloop read it from the older ${current.from} "${current.was}"`,
    'loop.trustLevel': `bloop read it from the older ${current.from} "${current.was}"`,
  }[current.from];
  if (!names.length) {
    process.stdout.write(`${current.mode}\n`);
    if (why) process.stderr.write(`bloop: ${why}${older ? '. bin/doctor --fix moves it to the top-level "mode"' : ''}\n`);
    return 0;
  }
  const to = names[0];
  checkModeName(to);
  personOnly('Changing the mode');
  if (current.from === 'mode' && current.mode === to) {
    process.stdout.write(`bloop mode · already ${to}, nothing changed\n`);
    return 0;
  }
  const c = mergeConfig(config, to);
  writeText(root, CONFIG, c.text);
  const lines = [`bloop mode · ${current.mode} → ${to}, written to ${CONFIG}`];
  if (why) lines.push(`Before this, ${why}.`);
  const diff = changes(current.mode, to, config?.value);
  lines.push('', diff.length ? 'What changes, from references/modes.md' : 'Who answers what stays the same.', ...diff);
  lines.push(
    '',
    'What stays in every mode: every check in checks.sh and every review finding must pass, and deploys,',
    'rollbacks, credentials, permissions and the mode itself wait for a person.',
    `Every /bloop:auto run follows the mode. /bloop:auto --all works the whole board in ${to}.`,
  );
  if (older) {
    lines.push(`${current.from} "${current.was}" is still in ${CONFIG} and is ignored now. bin/doctor --fix takes it out.`);
  }
  if (!config) lines.push(`${CONFIG} was created. ${NPX} init also enables the plugin for this project.`);
  process.stdout.write(lines.join('\n') + '\n');
  return 0;
}

// --- doctor ---------------------------------------------------------------------

async function doctor(args) {
  if (args.length) throw usage('bloop: doctor takes no arguments');
  const root = projectRoot();
  const rows = [];
  const check = (level, message, fix) => rows.push({ level, message, fix });
  const tryRead = (rel) => {
    try { return { file: readJson(root, rel) }; } catch (e) { return { error: e.message }; }
  };

  const s = tryRead(SETTINGS);
  if (s.error) check('fail', `${SETTINGS} is not valid JSON`, 'Fix it by hand');
  else if (!s.file) check('fail', `No ${SETTINGS}, so bloop is not enabled for this project`, `${NPX} init`);
  else {
    const v = isObject(s.file.value) ? s.file.value : {};
    if (v.enabledPlugins?.[PLUGIN_ID] === true) check('ok', `${SETTINGS} enables ${PLUGIN_ID}`);
    else check('fail', `${SETTINGS} does not enable ${PLUGIN_ID}`, `${NPX} init`);
    const m = v.extraKnownMarketplaces?.[MARKETPLACE];
    if (isDeepStrictEqual(m, MARKETPLACE_ENTRY)) check('ok', `${SETTINGS} declares the bloop marketplace, github groovycorp/bloop`);
    else if (m) check('info', `${SETTINGS} declares the bloop marketplace as ${JSON.stringify(m.source ?? m)}, not github groovycorp/bloop`, 'Leave it when it is a clone you work on');
    else check('fail', `${SETTINGS} does not declare the bloop marketplace, so a fresh clone cannot find the plugin`, `${NPX} init`);
  }
  const local = tryRead('.claude/settings.local.json');
  if (local.file?.value?.enabledPlugins?.[PLUGIN_ID] === false) {
    check('warn', `.claude/settings.local.json turns ${PLUGIN_ID} off on this machine`, 'Take that line out to use bloop here');
  }

  const c = tryRead(CONFIG);
  if (c.error) check('fail', `${CONFIG} is not valid JSON`, 'Fix it by hand');
  else if (!c.file) check('fail', `No ${CONFIG}`, `${NPX} init`);
  else {
    const m = readMode(c.file);
    if (m.from === 'mode') check('ok', `${CONFIG} sets mode ${m.mode}`);
    else if (m.from === 'invalid') check('fail', `mode ${JSON.stringify(m.was)} in ${CONFIG} is not lite, standard or strict, so bloop reads it as strict`, `${NPX} mode <lite|standard|strict>`);
    else if (m.from === 'default') check('warn', `${CONFIG} has no mode, so bloop runs as strict`, `${NPX} mode <lite|standard|strict>`);
    else check('warn', `${CONFIG} sets the mode the older way, ${m.from} "${m.was}", read as ${m.mode}`, 'bin/doctor --fix, after bin/doctor --dry-run');
  }

  const ignore = existsSync(join(root, '.gitignore')) ? readFileSync(join(root, '.gitignore'), 'utf8').split(/\r?\n/).map((l) => l.trim()) : [];
  const missing = IGNORE.filter((l) => !ignore.includes(l) && !ignore.includes(l.replace(/\/$/, '')));
  if (missing.length) check('warn', `.gitignore lacks ${missing.join(' ')}, so they can land in a commit`, `${NPX} init adds them`);
  else check('ok', `.gitignore has bloop's lines`);

  const list = installs();
  const found = installFor(root, list);
  if (!list) check('warn', `Could not ask ${claudeBin()} which plugins are installed`, 'Install Claude Code, or check `claude plugin list` works');
  else if (!found) check('warn', `bloop is not installed for this project on this machine, so Claude Code shows an "isn't installed here" error`, `claude plugin install ${PLUGIN_ID} --scope project`);
  else {
    check('ok', `bloop is installed at ${found.scope} scope${found.version ? `, version ${found.version}` : ''}`);
    if (found.scope !== 'user' && list.some((p) => p.scope === 'user')) {
      check('info', 'bloop is installed at both user and project scope. The project install is the one that loads here', '');
    }
  }

  const levelWidth = 5;
  const lines = [`bloop doctor · ${root}`, ''];
  for (const r of rows) lines.push(`${r.level.padEnd(levelWidth)} ${r.message}${r.fix ? `\n${' '.repeat(levelWidth + 1)}→ ${r.fix}` : ''}`);
  let failed = rows.some((r) => r.level === 'fail');

  const plugin = process.env.BLOOP_PLUGIN_ROOT || found?.installPath;
  const script = plugin && join(plugin, 'bin', 'doctor');
  lines.push('');
  if (script && existsSync(script)) {
    lines.push(`The plugin's own checks: ${script} --offline. The version check against GitHub is skipped, so nothing goes over the network`, '');
    process.stdout.write(lines.join('\n') + '\n');
    const r = spawnSync(script, ['--offline'], { cwd: root, stdio: 'inherit', env: { ...process.env, CLAUDE_PLUGIN_ROOT: plugin } });
    if (r.status !== 0) failed = true;
  } else {
    lines.push('No installed plugin was found, so only the files above were checked. Once it is installed, this also runs its bin/doctor');
    process.stdout.write(lines.join('\n') + '\n');
  }
  return failed ? 1 : 0;
}

// --- remove ---------------------------------------------------------------------

function countFiles(dir) {
  let n = 0;
  for (const e of readdirSync(dir, { withFileTypes: true })) n += e.isDirectory() ? countFiles(join(dir, e.name)) : 1;
  return n;
}

async function remove(args) {
  const flags = parseFlags(args, { purge: 'flag', yes: 'flag' });
  const root = projectRoot();
  const settings = readJson(root, SETTINGS);
  const bloopDir = join(root, '.bloop');

  // The purge is decided before anything is written, so a no changes nothing
  let purge = false;
  if (flags.purge && existsSync(bloopDir)) {
    personOnly('Deleting .bloop/');
    const n = countFiles(bloopDir);
    if (flags.yes) purge = true;
    else if (interactive()) purge = await confirm(`Delete .bloop/ and the ${n} file${n === 1 ? '' : 's'} in it, issues and config included? This cannot be undone`);
    else throw new Exit(64, 'bloop: there is no terminal to confirm deleting .bloop/. Pass --yes to delete it. Nothing was changed');
    if (!purge) {
      process.stdout.write('bloop remove · nothing was changed\n');
      return 0;
    }
  }

  const removed = [];
  if (settings) {
    if (!isObject(settings.value)) throw new Exit(1, `bloop: ${SETTINGS} is not a JSON object. Nothing was changed`);
    let { text } = settings;
    for (const [container, key] of [['enabledPlugins', PLUGIN_ID], ['extraKnownMarketplaces', MARKETPLACE]]) {
      const obj = settings.value[container];
      if (!isObject(obj) || !(key in obj)) continue;
      // A container that held only bloop's key goes with it
      if (Object.keys(obj).length === 1) text = deleteMember(text, [], container);
      else text = deleteMember(text, [container], key);
      removed.push(`${container} "${key}"`);
    }
    if (text !== settings.text) writeText(root, SETTINGS, text);
  }
  if (purge) rmSync(bloopDir, { recursive: true, force: true });

  const lines = [`bloop remove · ${root}`, ''];
  lines.push(`  ${SETTINGS.padEnd(23)} ${removed.length ? `removed ${removed.join(' · ')}` : settings ? 'had no bloop keys' : 'not there'}`);
  lines.push(`  ${'.bloop/'.padEnd(23)} ${purge ? 'deleted' : existsSync(bloopDir) ? 'kept. remove --purge deletes it' : 'not there'}`);
  lines.push('', `This machine may still have the plugin installed for this project. To take it off: claude plugin uninstall ${PLUGIN_ID} --scope project`);
  // The merge rule is the answer to a guardrails question, so it stays for a person to take out
  const allow = settings?.value?.permissions?.allow;
  if (Array.isArray(allow) && allow.some((r) => typeof r === 'string' && r.includes('/bin/ship" --merge'))) {
    lines.push(`permissions.allow in ${SETTINGS} still holds bloop's merge rule. Take it out by hand if nothing runs bloop's merge any more`);
  }
  process.stdout.write(lines.join('\n') + '\n');
  return 0;
}

// --- main -----------------------------------------------------------------------

async function main(argv) {
  const [cmd, ...rest] = argv;
  if (!cmd || cmd === 'help' || cmd === '-h' || cmd === '--help') {
    process.stdout.write(HELP);
    return 0;
  }
  if (cmd === '-v' || cmd === '--version') {
    process.stdout.write(`${PKG.version}\n`);
    return 0;
  }
  if (cmd === 'init') return init(rest);
  if (cmd === 'mode') return mode(rest);
  if (cmd === 'doctor') return doctor(rest);
  if (cmd === 'remove') return remove(rest);
  throw usage(`bloop: unknown command "${cmd}"`);
}

main(process.argv.slice(2)).then(
  (code) => { process.exitCode = code; },
  (e) => {
    if (!(e instanceof Exit)) throw e;
    process.stderr.write(e.message + '\n');
    process.exitCode = e.code;
  },
);
