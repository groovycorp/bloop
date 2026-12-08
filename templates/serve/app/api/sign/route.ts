import { signIssue, SIGN_KINDS, type SignKind } from '@/lib/bloop';
import { fromThisApp, ISSUE_ID } from '@/lib/local-request';
import { signerFor } from '@/lib/signer';

// A person's approval from the issue page. bin/sign writes the signature,
// exactly as /bloop:sign does, and refuses what there is nothing to sign.
export async function POST(req: Request) {
  if (!fromThisApp(req)) return Response.json({ error: 'only this app can sign' }, { status: 403 });

  let body: { issue?: unknown; kind?: unknown; by?: unknown };
  try {
    body = await req.json();
  } catch {
    return Response.json({ error: 'the body must be JSON' }, { status: 400 });
  }
  const { issue, kind } = body;
  if (typeof issue !== 'string' || !ISSUE_ID.test(issue)) return Response.json({ error: 'issue is not an issue id' }, { status: 400 });
  if (typeof kind !== 'string' || !SIGN_KINDS.includes(kind as SignKind)) {
    return Response.json({ error: `kind is one of ${SIGN_KINDS.join(', ')}` }, { status: 400 });
  }

  const signer = await signerFor(body.by);
  if (!signer.ok) return Response.json({ error: signer.error, needName: true }, { status: 400 });

  const result = await signIssue(issue, kind as SignKind, signer.by);
  if (!result.ok) return Response.json({ error: result.error }, { status: 422 });
  return Response.json({ ok: true, output: result.value.trim() });
}
