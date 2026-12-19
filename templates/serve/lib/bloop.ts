import { execFile } from 'node:child_process';
import { readdir, readFile } from 'node:fs/promises';
import path from 'node:path';

// bin/serve writes both into .env.local: the project this app shows, and the
// plugin's bin/ whose job, qa and sign scripts own every write to its files.
const root = process.env.BLOOP_ROOT;
const bin = process.env.BLOOP_BIN;

export type Result<T> = { ok: true; value: T } | { ok: false; error: string };

export interface Issue {
  id: string;
  title: string;
  archived: boolean;
  box: number;
  state: string | null;
  risk: string | null;
  skill: string | null;
  waiting: string | null;
  answered: number;
  slices: { total: number; done: number };
  next: string | null;
  column: string | null;
}

export type QuestionStatus = 'open' | 'answered' | 'closed';

export interface Question {
  issue: string;
  n: string;
  status: QuestionStatus;
  askedAt: string;
  askedBy: string;
  title: string;
  options: string[];
  recommended: string | null;
  answer: string | null;
  answeredBy: string | null;
  answeredAt: string | null;
  body: string;
}

// bin/qa writes "none" for a header with no value
type RawQuestion = Omit<Question, 'options' | 'recommended' | 'answer' | 'answeredBy' | 'answeredAt'> &
  Record<'options' | 'recommended' | 'answer' | 'answeredBy' | 'answeredAt', string>;

const orNull = (v: string) => (v === '' || v === 'none' ? null : v);

function run(script: 'job' | 'qa' | 'sign', args: string[]): Promise<Result<string>> {
  if (!root || !bin) {
    return Promise.resolve({ ok: false, error: 'BLOOP_ROOT and BLOOP_BIN are not set. Start this app with bin/serve.' });
  }
  return new Promise((resolve) => {
    execFile(path.join(bin, script), args, { cwd: root, maxBuffer: 32 * 1024 * 1024 }, (err, stdout, stderr) => {
      if (err) resolve({ ok: false, error: stderr.trim() || err.message });
      else resolve({ ok: true, value: stdout });
    });
  });
}

function parse<T>(r: Result<string>, script: string, pick: (json: unknown) => T): Result<T> {
  if (!r.ok) return r;
  try {
    return { ok: true, value: pick(JSON.parse(r.value)) };
  } catch (cause) {
    return { ok: false, error: `${script} printed JSON this app cannot read: ${cause instanceof Error ? cause.message : String(cause)}` };
  }
}

export async function getIssues(): Promise<Result<Issue[]>> {
  return parse(await run('job', ['--all']), 'bin/job', (j) => (j as { issues: Issue[] }).issues);
}

export async function getQuestions(): Promise<Result<Question[]>> {
  return parse(await run('qa', ['list']), 'bin/qa', (j) =>
    (j as { questions: RawQuestion[] }).questions.map((q) => ({
      ...q,
      options: q.options === 'none' || q.options === '' ? [] : q.options.split('|'),
      recommended: orNull(q.recommended),
      answer: orNull(q.answer),
      answeredBy: orNull(q.answeredBy),
      answeredAt: orNull(q.answeredAt),
    })),
  );
}

export function answerQuestion(issue: string, n: string, answer: string, by?: string): Promise<Result<string>> {
  return run('qa', ['answer', issue, n, answer, ...(by ? ['--by', by] : [])]);
}

// The name bin/sign and bin/qa answer with. Null means the page must ask the person
export function gitUserName(): Promise<string | null> {
  if (!root) return Promise.resolve(null);
  return new Promise((resolve) => {
    execFile('git', ['config', 'user.name'], { cwd: root }, (err, stdout) => resolve(err ? null : stdout.trim() || null));
  });
}

// What a person signs from the issue page. bin/sign's write kind, a grant on a
// protected path, stays with /bloop:sign: it needs a path and a time to sign.
export const SIGN_KINDS = ['go', 'restate', 'plan', 'merge'] as const;
export type SignKind = (typeof SIGN_KINDS)[number];

export function signIssue(issue: string, kind: SignKind, by?: string): Promise<Result<string>> {
  return run('sign', [issue, kind, ...(by ? ['--by', by] : [])]);
}

export interface IssueFile {
  name: string;
  text: string;
}

// The files of one issue, in the order the loop writes them. A file in a folder,
// such as review/round-1/review-code.md, sorts in after the file its folder follows.
const FILE_ORDER = ['issue.md', 'debug.md', 'intake.md', 'restate.md', 'spec.md', 'brief.md', 'build.md', 'decision.md', 'deliver.md', 'retro.md', 'auto.md', 'signatures.md'];
const FOLDER_AFTER: Record<string, string> = { evidence: 'build.md', review: 'build.md' };
const rank = (name: string) => {
  const [top, ...rest] = name.split('/');
  if (rest.length > 0) return top in FOLDER_AFTER ? FILE_ORDER.indexOf(FOLDER_AFTER[top]) + 0.5 : FILE_ORDER.length;
  const i = FILE_ORDER.indexOf(name);
  return i === -1 ? FILE_ORDER.length : i;
};

export async function getIssueFiles(issue: string): Promise<Result<IssueFile[]>> {
  const dir = await run('job', ['--dir', issue]);
  if (!dir.ok) return dir;
  try {
    const root = dir.value.trim();
    const names = (await readdir(root, { recursive: true }))
      .map((n) => n.split(path.sep).join('/'))
      // Questions show above the files, with their answer form
      .filter((n) => n.endsWith('.md') && !n.startsWith('qa/'))
      .sort((a, b) => rank(a) - rank(b) || a.localeCompare(b, undefined, { numeric: true }));
    return { ok: true, value: await Promise.all(names.map(async (name) => ({ name, text: await readFile(path.join(root, name), 'utf8') }))) };
  } catch (cause) {
    return { ok: false, error: `cannot read the files of ${issue}: ${cause instanceof Error ? cause.message : String(cause)}` };
  }
}

const header = (text: string | undefined, key: string) => text?.match(new RegExp(`^${key}:[ \\t]*(.*)$`, 'm'))?.[1].trim() ?? null;

export interface PendingSignature {
  kind: SignKind;
  file: string;
  label: string;
  explain: string;
}

// The signatures this issue waits on, read from the same header lines bin/job reads
export function pendingSignatures(issue: Issue, files: IssueFile[]): PendingSignature[] {
  const text = (name: string) => files.find((f) => f.name === name)?.text;
  const restate = text('restate.md');
  const spec = text('spec.md');
  const decision = text('decision.md');
  const pending: PendingSignature[] = [];
  const confirmed = header(restate, 'CONFIRMED') === 'yes';
  // standard signs the restate and the plan together, on the brief
  if (issue.state === 'awaiting-go') {
    pending.push({ kind: 'go', file: 'brief.md', label: 'Sign the brief', explain: 'Sets CONFIRMED: yes in restate.md and APPROVED: yes in spec.md, and grants the protected paths the brief lists. Box 4 Build starts from it.' });
    return pending;
  }
  if (restate !== undefined && !confirmed && issue.state === 'awaiting-human') {
    pending.push({ kind: 'restate', file: 'restate.md', label: 'Confirm the scope', explain: 'Sets CONFIRMED: yes in restate.md. Box 3 Planning starts from it.' });
  }
  if (spec !== undefined && confirmed && header(spec, 'APPROVED') !== 'yes' && issue.state === 'awaiting-approval') {
    pending.push({ kind: 'plan', file: 'spec.md', label: 'Approve the plan', explain: 'Sets APPROVED: yes in spec.md. Box 4 Build starts from it.' });
  }
  const verdict = decision?.split('\n', 1)[0].trim();
  if ((verdict === 'APPROVE' || verdict === 'ESCALATE') && header(decision, 'APPROVED-BY') === null && (issue.state === 'approved' || issue.state === 'escalated')) {
    pending.push({
      kind: 'merge',
      file: 'decision.md',
      label: 'Approve and merge',
      explain: `Signs decision.md, then merges the branch into the base: through gh when the project has a remote, locally otherwise. The approver said ${verdict}.`,
    });
  }
  return pending;
}
