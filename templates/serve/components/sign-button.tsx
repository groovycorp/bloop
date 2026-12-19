'use client';

import { useRouter } from 'next/navigation';
import { useState, useTransition } from 'react';
import { NameField, useSignerName } from '@/components/signer-name';

interface Props {
  issue: string;
  kind: 'go' | 'restate' | 'plan' | 'merge';
  label: string;
  // The git user name, or null when the person must type a name
  signer: string | null;
}

// Two clicks: the first shows what signing does, the second signs
export function SignButton({ issue, kind, label, signer }: Props) {
  const router = useRouter();
  const [armed, setArmed] = useState(false);
  const [error, setError] = useState<string>();
  const [pending, startTransition] = useTransition();
  const typed = useSignerName(signer === null);

  function sign() {
    setError(undefined);
    startTransition(async () => {
      const res = await fetch('/api/sign', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ issue, kind, by: signer === null ? typed.name : undefined }),
      });
      setArmed(false);
      if (res.ok) {
        typed.remember();
        router.refresh();
        return;
      }
      const body = (await res.json().catch(() => ({}))) as { error?: string };
      setError(body.error ?? `the server answered ${res.status}`);
    });
  }

  return (
    <div className="flex flex-col gap-2">
      {armed && signer === null ? <NameField value={typed.name} onChange={typed.setName} /> : null}
      <div className="flex flex-wrap items-center gap-2">
        {armed ? (
          <>
            <button
              type="button"
              onClick={sign}
              disabled={pending || !typed.ready}
              className="rounded-md bg-fd-primary px-4 py-1.5 text-sm font-medium text-fd-primary-foreground disabled:opacity-50"
            >
              {pending ? 'Signing' : `Yes, ${label.toLowerCase()}`}
            </button>
            <button type="button" onClick={() => setArmed(false)} disabled={pending} className="rounded-md border px-4 py-1.5 text-sm hover:bg-fd-accent">
              Cancel
            </button>
          </>
        ) : (
          <button type="button" onClick={() => setArmed(true)} className="rounded-md border border-fd-primary px-4 py-1.5 text-sm font-medium text-fd-primary hover:bg-fd-primary/10">
            {label}
          </button>
        )}
      </div>
      {error ? <pre className="whitespace-pre-wrap font-mono text-xs text-red-600 dark:text-red-400">{error}</pre> : null}
    </div>
  );
}
