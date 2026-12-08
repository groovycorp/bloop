import { answerQuestion } from '@/lib/bloop';
import { fromThisApp, ISSUE_ID } from '@/lib/local-request';
import { signerFor } from '@/lib/signer';

const QUESTION_N = /^[0-9]+$/;

export async function POST(req: Request) {
  if (!fromThisApp(req)) return Response.json({ error: 'only this app can answer questions' }, { status: 403 });

  let body: { issue?: unknown; n?: unknown; answer?: unknown; by?: unknown };
  try {
    body = await req.json();
  } catch {
    return Response.json({ error: 'the body must be JSON' }, { status: 400 });
  }
  const { issue, n, answer } = body;
  if (typeof issue !== 'string' || !ISSUE_ID.test(issue)) return Response.json({ error: 'issue is not an issue id' }, { status: 400 });
  if (typeof n !== 'string' || !QUESTION_N.test(n)) return Response.json({ error: 'n is not a question number' }, { status: 400 });
  if (typeof answer !== 'string' || answer.trim() === '') return Response.json({ error: 'an empty answer is not an answer' }, { status: 400 });

  const signer = await signerFor(body.by);
  if (!signer.ok) return Response.json({ error: signer.error, needName: true }, { status: 400 });

  const result = await answerQuestion(issue, n, answer.trim(), signer.by);
  if (!result.ok) return Response.json({ error: result.error }, { status: 422 });
  return Response.json({ ok: true, output: result.value.trim() });
}
