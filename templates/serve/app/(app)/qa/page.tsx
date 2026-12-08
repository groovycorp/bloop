import { getQuestions, gitUserName, type Question } from '@/lib/bloop';
import { AnswerForm } from '@/components/answer-form';
import { AutoRefresh } from '@/components/auto-refresh';
import { CommandError } from '@/components/command-error';
import { Markdown } from '@/components/markdown';

export const dynamic = 'force-dynamic';

export default async function QAPage() {
  const [questions, signer] = await Promise.all([getQuestions(), gitUserName()]);
  return (
    <main className="mx-auto w-full max-w-3xl px-4 py-8">
      <AutoRefresh />
      <h1 className="mb-1 text-2xl font-semibold">Questions</h1>
      <p className="mb-6 text-sm text-fd-muted-foreground">What the agents are waiting on. An answer goes into the issue, and the next run carries it on.</p>
      {questions.ok ? <Questions all={questions.value} signer={signer} /> : <CommandError what="bin/qa list" error={questions.error} />}
    </main>
  );
}

function Questions({ all, signer }: { all: Question[]; signer: string | null }) {
  const open = all.filter((q) => q.status === 'open');
  const done = all.filter((q) => q.status !== 'open');
  return (
    <div className="flex flex-col gap-6">
      {open.length === 0 ? <p className="rounded-lg border bg-fd-card p-4 text-sm">Nothing is waiting on you.</p> : null}
      {open.map((q) => (
        <article key={`${q.issue}/${q.n}`} className="rounded-xl border bg-fd-card p-5">
          <Meta q={q} />
          <h2 className="mt-1 text-lg font-semibold">{q.title}</h2>
          <div className="prose mt-3 max-w-none">
            <Markdown>{q.body}</Markdown>
          </div>
          <AnswerForm issue={q.issue} n={q.n} options={q.options} recommended={q.recommended} signer={signer} />
        </article>
      ))}
      {done.length > 0 ? (
        <section className="flex flex-col gap-2">
          <h2 className="text-sm font-medium text-fd-muted-foreground">Answered</h2>
          {done.map((q) => (
            <details key={`${q.issue}/${q.n}`} className="rounded-lg border bg-fd-card px-4 py-3">
              <summary className="cursor-pointer text-sm">
                <span className="font-medium">{q.title}</span>
                <span className="text-fd-muted-foreground">
                  {' · '}
                  {q.answer} · {q.answeredBy ?? 'unknown'} · {q.status}
                </span>
              </summary>
              <div className="mt-3 border-t pt-3">
                <Meta q={q} />
                <p className="mt-2 text-sm">
                  <span className="font-medium">Answer:</span> {q.answer}
                  <span className="text-fd-muted-foreground">
                    {' '}
                    by {q.answeredBy ?? 'unknown'} at {q.answeredAt ?? 'an unknown time'}
                  </span>
                </p>
                <div className="prose mt-3 max-w-none">
                  <Markdown>{q.body}</Markdown>
                </div>
              </div>
            </details>
          ))}
        </section>
      ) : null}
    </div>
  );
}

function Meta({ q }: { q: Question }) {
  return (
    <p className="font-mono text-xs text-fd-muted-foreground">
      {q.issue} #{q.n} · asked by {q.askedBy} at {q.askedAt}
    </p>
  );
}
