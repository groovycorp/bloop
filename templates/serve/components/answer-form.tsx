'use client';

import { useRouter } from 'next/navigation';
import { useState, useTransition, type FormEvent } from 'react';
import { NameField, useSignerName } from '@/components/signer-name';

interface Props {
  issue: string;
  n: string;
  options: string[];
  recommended: string | null;
  // The git user name, or null when the person must type a name
  signer: string | null;
}

export function AnswerForm({ issue, n, options, recommended, signer }: Props) {
  const router = useRouter();
  const [answer, setAnswer] = useState('');
  const [error, setError] = useState<string>();
  const [pending, startTransition] = useTransition();
  const typed = useSignerName(signer === null);

  function submit(e: FormEvent) {
    e.preventDefault();
    setError(undefined);
    startTransition(async () => {
      const res = await fetch('/api/qa/answer', {
        method: 'POST',
        headers: { 'content-type': 'application/json' },
        body: JSON.stringify({ issue, n, answer, by: signer === null ? typed.name : undefined }),
      });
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
    <form onSubmit={submit} className="mt-4 flex flex-col gap-3">
      {options.length > 0 ? (
        <div className="flex flex-wrap gap-2">
          {options.map((option, i) => (
            <button
              key={option}
              type="button"
              onClick={() => setAnswer(option)}
              aria-pressed={answer === option}
              className={`rounded-md border px-3 py-1.5 text-sm transition-colors ${
                answer === option ? 'border-fd-primary bg-fd-primary text-fd-primary-foreground' : 'bg-fd-background hover:bg-fd-accent'
              }`}
            >
              <span className="mr-1.5 opacity-60">{i + 1}.</span>
              {option}
              {option === recommended ? <span className="ml-1.5 text-xs opacity-75">(recommended)</span> : null}
            </button>
          ))}
        </div>
      ) : null}
      <textarea
        value={answer}
        onChange={(e) => setAnswer(e.target.value)}
        placeholder={options.length > 0 ? 'Pick an option above, or write your own answer' : 'Your answer'}
        rows={2}
        className="w-full rounded-md border bg-fd-background px-3 py-2 text-sm outline-none focus:border-fd-primary"
      />
      {signer === null ? <NameField value={typed.name} onChange={typed.setName} /> : null}
      <div className="flex items-center gap-3">
        <button
          type="submit"
          disabled={pending || answer.trim() === '' || !typed.ready}
          className="rounded-md bg-fd-primary px-4 py-1.5 text-sm font-medium text-fd-primary-foreground disabled:opacity-50"
        >
          {pending ? 'Sending' : 'Answer'}
        </button>
        {signer ? <span className="text-xs text-fd-muted-foreground">as {signer}</span> : null}
        {error ? <pre className="whitespace-pre-wrap font-mono text-xs text-red-600 dark:text-red-400">{error}</pre> : null}
      </div>
    </form>
  );
}
