import type { Issue } from '@/lib/bloop';

// The folders of bin/job --board, in its order. Keep the keys in step with
// board_group() in bin/job.
export const COLUMNS = [
  { key: '0-waiting', label: 'Waiting on a person' },
  { key: '1-broken', label: 'Broken' },
  { key: '2-intake', label: 'Box 2 Issue/Story/Task' },
  { key: '3-plan', label: 'Box 3 Planning' },
  { key: '4-build', label: 'Box 4 Build' },
  { key: '5-review', label: 'Box 5 Review' },
  { key: '6-ship', label: 'Box 6 Deliver' },
  { key: '7-done', label: 'Done' },
  { key: '8-rejected', label: 'Rejected' },
] as const;

export type ColumnKey = (typeof COLUMNS)[number]['key'];

const COLUMN_KEYS = new Set<string>(COLUMNS.map((c) => c.key));

// bin/job places every issue itself, with board_group(), and says where in its
// "column" field. Reading it here means the two boards cannot disagree.
export function columnOf(issue: Issue): ColumnKey {
  return issue.column && COLUMN_KEYS.has(issue.column) ? (issue.column as ColumnKey) : '1-broken';
}

export function groupIssues(issues: Issue[]): Map<ColumnKey, Issue[]> {
  const groups = new Map<ColumnKey, Issue[]>(COLUMNS.map((c) => [c.key, []]));
  for (const issue of issues) groups.get(columnOf(issue))!.push(issue);
  return groups;
}
