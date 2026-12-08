import type { ReactNode } from 'react';
import Link from 'next/link';
import { getIssues, type Issue } from '@/lib/bloop';
import { COLUMNS, groupIssues } from '@/lib/board';
import { AutoRefresh } from '@/components/auto-refresh';
import { CommandError } from '@/components/command-error';
import { ScrollArea } from '@/components/ui/scroll-area';

export const dynamic = 'force-dynamic';

export default async function BoardPage() {
  const issues = await getIssues();
  return (
    <main className="w-full px-4 py-8">
      <AutoRefresh />
      <h1 className="mb-1 text-2xl font-semibold">Board</h1>
      <p className="mb-6 text-sm text-fd-muted-foreground">Every issue, by where it sits, refreshed every few seconds. Open a card to read its files and sign what waits on you.</p>
      {issues.ok ? <Columns issues={issues.value} /> : <CommandError what="bin/job --all" error={issues.error} />}
    </main>
  );
}

function Columns({ issues }: { issues: Issue[] }) {
  const groups = groupIssues(issues);
  return (
    <ScrollArea orientation="horizontal" className="w-full">
      <div className="flex w-max items-start gap-4 pb-4">
        {COLUMNS.map((col) => {
          const cards = groups.get(col.key)!;
          return (
            <section key={col.key} className="flex w-72 shrink-0 flex-col gap-3 rounded-xl border bg-fd-secondary/50 p-3">
              <h2 className="flex items-center justify-between text-sm font-medium">
                {col.label}
                <span className="rounded-full bg-fd-background px-2 text-xs text-fd-muted-foreground">{cards.length}</span>
              </h2>
              {cards.length === 0 ? <p className="text-xs text-fd-muted-foreground">Nothing here</p> : null}
              {/* The viewport, not the root, takes the cap: shadcn's viewport is h-full */}
              <ScrollArea className="[&>[data-slot=scroll-area-viewport]]:max-h-[calc(100vh-15rem)]">
                <div className="flex flex-col gap-3 pr-2">
                  {cards.map((issue) => (
                    <Card key={issue.id} issue={issue} />
                  ))}
                </div>
              </ScrollArea>
            </section>
          );
        })}
      </div>
    </ScrollArea>
  );
}

function Card({ issue }: { issue: Issue }) {
  return (
    <Link
      href={`/issues/${issue.id}`}
      className="flex flex-col gap-2 rounded-lg border bg-fd-card p-3 text-sm shadow-sm transition-colors hover:border-fd-primary/60 focus-visible:outline-2 focus-visible:outline-fd-ring"
    >
      <h3 className="font-medium leading-snug">{issue.title}</h3>
      <div className="flex flex-wrap gap-1.5 text-xs">
        <Tag>{issue.id}</Tag>
        {issue.state ? <Tag>{issue.state}</Tag> : null}
        {issue.risk ? <Tag>risk {issue.risk}</Tag> : null}
        {issue.slices.total > 0 ? (
          <Tag>
            {issue.slices.done}/{issue.slices.total} slices
          </Tag>
        ) : null}
        {issue.archived ? <Tag>archived</Tag> : null}
      </div>
      {issue.waiting ? (
        <span className="rounded-md bg-amber-500/15 px-2 py-1 text-xs text-amber-700 dark:text-amber-300">Waiting: {issue.waiting}</span>
      ) : null}
      {issue.answered > 0 ? (
        <span className="rounded-md bg-emerald-500/15 px-2 py-1 text-xs text-emerald-700 dark:text-emerald-300">
          {issue.answered} answered, ready to carry on
        </span>
      ) : null}
      {issue.next ? <p className="text-xs text-fd-muted-foreground">{issue.next}</p> : null}
    </Link>
  );
}

function Tag({ children }: { children: ReactNode }) {
  return <span className="rounded border bg-fd-background px-1.5 py-0.5 font-mono text-fd-muted-foreground">{children}</span>;
}
