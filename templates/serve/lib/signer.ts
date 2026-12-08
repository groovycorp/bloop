import { gitUserName } from '@/lib/bloop';

const TYPED_NAME = /^[^\x00-\x1f\x7f\\]{1,80}$/;

export type Signer = { ok: true; by?: string } | { ok: false; error: string };

// The git user name always wins. A name typed on the page counts only when the
// project has none, so nobody answers or signs as someone else.
export async function signerFor(typed: unknown): Promise<Signer> {
  if (await gitUserName()) return { ok: true };
  const name = typeof typed === 'string' ? typed.trim() : '';
  if (!TYPED_NAME.test(name)) return { ok: false, error: 'this project has no git user name, so type your name, up to 80 characters' };
  return { ok: true, by: name };
}
