#!/usr/bin/env node
// bloop · cli/bloop.mjs
//
// The npm installer. It sets bloop up for one project, the one it runs in, and
// never touches ~/.claude. The plugin itself still loads from the GitHub
// marketplace: this package only writes the project's files.
//
// Node built-ins only, so npx has nothing to install.

import { existsSync, mkdirSync, readFileSync, realpathSync, writeFileSync } from 'node:fs';
import { execFileSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';
import { dirname, join } from 'node:path';
import { emitKeypressEvents } from 'node:readline';
import { isDeepStrictEqual } from 'node:util';
import { parse, setMember } from './json-edit.mjs';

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
  help             this text

Options
  -h, --help       this text
  -v, --version    the version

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
    throw usage('bloop: there is no terminal to ask which mode. Pass --mode lite, standard or strict, or --yes for standard');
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
  lines.push('Nothing outside this folder was written. ~/.claude was not touched.', '', ...nextSteps(root));
  process.stdout.write(lines.join('\n') + '\n');
  return 0;
}

function nextSteps(root) {
  const found = installFor(root, installs());
  const steps = ['Commit .claude/settings.json, .bloop/config.json and .gitignore, so everyone who clones gets the same setup'];
  if (found) {
    steps.push(`Open Claude Code here and run /bloop:init. bloop is already installed at ${found.scope} scope on this machine`);
  } else {
    steps.push(
      'Open Claude Code here and trust the folder. Claude Code then adds the bloop marketplace named in .claude/settings.json',
      `In a terminal here, install the plugin for this project, then run /reload-plugins in the session:\n       claude plugin install ${PLUGIN_ID} --scope project\n     Everyone who clones runs this once`,
      'Run /bloop:init',
    );
  }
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
