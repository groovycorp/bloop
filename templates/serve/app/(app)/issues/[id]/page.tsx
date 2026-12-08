import type { ReactNode } from 'react';
import Link from 'next/link';
import { notFound } from 'next/navigation';
import { getIssueFiles, getIssues, getQuestions, gitUserName, pendingSignatures, type Issue, type IssueFile } from '@/lib/bloop';
import { ISSUE_ID } from '@/lib/local-request';
import { columnOf, COLUMNS } from '@/lib/board';
import { AnswerForm } from '@/components/answer-form';
import { AutoRefresh } from '@/components/auto-refresh';
import { CommandError } from '@/components/command-error';
import { Markdown } from '@/components/markdown';
import { SignButton } from '@/components/sign-button';
import { ScrollArea } from '@/components/ui/scroll-area';

export const dynamic = 'force-dynamic';

export default async function IssuePage({ params, searchParams }: { params: Promise<{ id: string }>; searchParams: Promise<{ file?: string }> }) {
  const { id } = await params;
  const { file } = await searchParams;
  if (!ISSUE_ID.test(id)) notFound();

  const [issues, files, questions, signer] = await Promise.all([getIssues(), getIssueFiles(id), getQuestions(), gitUserName()]);
  if (!issues.ok) return <Shell><CommandError what="bin/job --all" error={issues.error} /></Shell>;
  const issue = issues.value.find((i) => i.id === id);
  if (!issue) notFound();
  if (!files.ok) return <Shell><CommandError what={`bin/job --dir ${id}`} error={files.error} /></Shell>;

  const pending = pendingSignatures(issue, files.value);
  const shown = files.value.find((f) => f.name === (file ?? pending[0]?.file)) ?? files.value[0];
  const open = questions.ok ? questions.value.filter((q) => q.issue === id && q.status === 'open') : [];

  return (
    <Shell>
      <Header issue={issue} />
      {pending.length > 0 ? (
        <section className="mb-6 flex flex-col gap-4 rounded-xl border border-fd-primary/40 bg-fd-primary/5 p-5">
          <h2 className="text-sm font-semibold">Waiting on your signature</h2>
          {pending.map((p) => (
            <div key={p.kind} className="flex flex-col gap-2">
              <p className="text-sm">
                <Link href={`?file=${encodeURIComponent(p.file)}`} className="font-mono text-xs underline">{p.file}</Link> · {p.explain} Read it before you sign.{' '}
                {signer ? `You sign as ${signer}, from git config user.name.` : 'This project has no git user name, so you type your name when you sign.'}
              </p>
              <SignButton issue={id} kind={p.kind} label={p.label} signer={signer} />
            </div>
          ))}
        </section>
      ) : null}
      {open.map((q) => (
        <section key={q.n} className="mb-6 rounded-xl border bg-fd-card p-5">
          <p className="font-mono text-xs text-fd-muted-foreground">question #{q.n} · asked by {q.askedBy} at {q.askedAt}</p>
          <h2 className="mt-1 text-lg font-semibold">{q.title}</h2>
          <div className="prose mt-3 max-w-none">
            <Markdown>{q.body}</Markdown>
          </div>
          <AnswerForm issue={q.issue} n={q.n} options={q.options} recommended={q.recommended} signer={signer} />
        </section>
      ))}
      {shown ? <Files files={files.value} shown={shown} /> : <p className="text-sm text-fd-muted-foreground">This issue has no files yet.</p>}
    </Shell>
  );
}

function Shell({ children }: { children: ReactNode }) {
  return (
    <main className="mx-auto w-full max-w-5xl px-4 py-8">
      <AutoRefresh />
      <Link href="/board" className="mb-4 inline-block text-sm text-fd-muted-foreground hover:underline">
        ← Board
      </Link>
      {children}
    </main>
  );
}

function Header({ issue }: { issue: Issue }) {
  const column = COLUMNS.find((c) => c.key === columnOf(issue))!.label;
  return (
    <header className="mb-6">
      <h1 className="text-2xl font-semibold">{issue.title}</h1>
      <div className="mt-2 flex flex-wrap gap-1.5 text-xs">
        <Tag>{issue.id}</Tag>
        <Tag>{column}</Tag>
        {issue.state ? <Tag>{issue.state}</Tag> : null}
        {issue.risk ? <Tag>risk {issue.risk}</Tag> : null}
        {issue.slices.total > 0 ? <Tag>{issue.slices.done}/{issue.slices.total} slices</Tag> : null}
        {issue.archived ? <Tag>archived</Tag> : null}
      </div>
      {issue.next ? <p className="mt-3 text-sm text-fd-muted-foreground">Next: {issue.next}</p> : null}
    </header>
  );
}

function Files({ files, shown }: { files: IssueFile[]; shown: IssueFile }) {
  return (
    <section className="overflow-hidden rounded-xl border bg-fd-card">
      <ScrollArea orientation="horizontal" className="border-b">
        <nav className="flex w-max gap-1 p-2">
          {files.map((f) => (
            <Link
              key={f.name}
              href={`?file=${encodeURIComponent(f.name)}`}
              scroll={false}
              aria-current={f.name === shown.name ? 'page' : undefined}
              className={`rounded-md px-3 py-1.5 font-mono text-xs ${f.name === shown.name ? 'bg-fd-primary text-fd-primary-foreground' : 'hover:bg-fd-accent'}`}
            >
              {f.name}
            </Link>
          ))}
        </nav>
      </ScrollArea>
      {/* The viewport takes the cap, so a short file stays short: shadcn's viewport is h-full */}
      <ScrollArea className="[&>[data-slot=scroll-area-viewport]]:max-h-[65vh]">
        <FileBody text={shown.text} />
      </ScrollArea>
    </section>
  );
}

// The KEY: value lines at the top of an issue file are for scripts. Show them as
// a table, or markdown runs them together into one line.
function FileBody({ text }: { text: string }) {
  const lines = text.split('\n');
  let end = 0;
  while (end < lines.length && /^[A-Z][A-Z0-9-]*:/.test(lines[end])) end++;
  const fields = lines.slice(0, end).map((l) => {
    const i = l.indexOf(':');
    return [l.slice(0, i), l.slice(i + 1).trim()] as const;
  });
  return (
    <div className="p-5">
      {fields.length > 0 ? (
        <dl className="mb-4 grid grid-cols-[max-content_1fr] gap-x-4 gap-y-1 rounded-lg border bg-fd-background p-3 font-mono text-xs">
          {fields.map(([k, v]) => (
            <div key={k} className="contents">
              <dt className="text-fd-muted-foreground">{k}</dt>
              <dd>{v}</dd>
            </div>
          ))}
        </dl>
      ) : null}
      <div className="prose max-w-none">
        <Markdown>{lines.slice(end).join('\n')}</Markdown>
      </div>
    </div>
  );
}

function Tag({ children }: { children: ReactNode }) {
  return <span className="rounded border bg-fd-background px-1.5 py-0.5 font-mono text-fd-muted-foreground">{children}</span>;
}
