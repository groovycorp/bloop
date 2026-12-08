import type { Issue } from '@/lib/bloop';

// The folders of bin/job --board, in its order. Keep the keys and columnOf in step
// with board_group() in bin/job, so this board and that one never disagree.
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

const WAITING_STATES = new Set(['needs-info', 'awaiting-human', 'escalated', 'blocked']);
const BOX_COLUMN: Record<number, ColumnKey> = { 2: '2-intake', 3: '3-plan', 4: '4-build', 5: '5-review' };

export function columnOf(issue: Issue): ColumnKey {
  const { state } = issue;
  if (issue.waiting) return '0-waiting';
  // A low-risk plan approves itself, so nobody is waiting on it
  if (state === 'awaiting-approval' && issue.risk !== 'low') return '0-waiting';
  if (state && WAITING_STATES.has(state)) return '0-waiting';
  if (state?.startsWith('bad-')) return '1-broken';
  if (state === 'done') return '7-done';
  // Rolled back with its retro written: nothing left but the archive
  if (state === 'rolled-back') return issue.skill ? '6-ship' : '7-done';
  if (state === 'rejected') return '8-rejected';
  return BOX_COLUMN[issue.box] ?? '6-ship';
}

export function groupIssues(issues: Issue[]): Map<ColumnKey, Issue[]> {
  const groups = new Map<ColumnKey, Issue[]>(COLUMNS.map((c) => [c.key, []]));
  for (const issue of issues) groups.get(columnOf(issue))!.push(issue);
  return groups;
}
