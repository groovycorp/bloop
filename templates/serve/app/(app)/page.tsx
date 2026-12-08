import Link from 'next/link';
import type { ReactNode } from 'react';
import { getIssues, getQuestions } from '@/lib/bloop';
import { columnOf } from '@/lib/board';
import { docsExist } from '@/lib/source';
import { AutoRefresh } from '@/components/auto-refresh';

export const dynamic = 'force-dynamic';

export default async function Home() {
  const [issues, questions] = await Promise.all([getIssues(), getQuestions()]);
  const open = questions.ok ? questions.value.filter((q) => q.status === 'open').length : null;
  const waiting = issues.ok ? issues.value.filter((i) => columnOf(i) === '0-waiting').length : null;

  return (
    <main className="mx-auto w-full max-w-4xl px-4 py-12">
      <AutoRefresh />
      <h1 className="text-3xl font-semibold">{process.env.BLOOP_TITLE ?? 'bloop'}</h1>
      <p className="mt-2 text-fd-muted-foreground">The product docs, the board, and the questions waiting on a person.</p>
      <div className="mt-8 grid gap-4 sm:grid-cols-3">
        <Area href="/docs" title="Docs" note={docsExist() ? 'What the product does, and how.' : 'No docs yet. Run /bloop:serve.'} />
        <Area
          href="/board"
          title="Board"
          note={issues.ok ? `${issues.value.length} issues, ${waiting} waiting on a person.` : 'bin/job failed. Open the board to see why.'}
        />
        <Area
          href="/qa"
          title="Q&A"
          note={open === null ? 'bin/qa failed. Open Q&A to see why.' : open === 0 ? 'Nothing is waiting on you.' : `${open} open question${open === 1 ? '' : 's'}.`}
          loud={!!open}
        />
      </div>
    </main>
  );
}

function Area({ href, title, note, loud }: { href: string; title: string; note: ReactNode; loud?: boolean }) {
  return (
    <Link
      href={href}
      className={`rounded-xl border bg-fd-card p-5 transition-colors hover:bg-fd-accent ${loud ? 'border-amber-500/60' : ''}`}
    >
      <h2 className="font-semibold">{title}</h2>
      <p className="mt-1 text-sm text-fd-muted-foreground">{note}</p>
    </Link>
  );
}
