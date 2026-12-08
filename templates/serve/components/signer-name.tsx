'use client';

import { useEffect, useState } from 'react';

const KEY = 'bloop-signer-name';

// Only for a project with no git user name: the person types a name once, and
// this browser remembers it for the next answer or signature
export function useSignerName(needed: boolean) {
  const [name, setName] = useState('');
  useEffect(() => {
    if (needed) setName(localStorage.getItem(KEY) ?? '');
  }, [needed]);
  return {
    name,
    setName,
    ready: !needed || name.trim() !== '',
    remember: () => {
      if (needed && name.trim()) localStorage.setItem(KEY, name.trim());
    },
  };
}

export function NameField({ value, onChange }: { value: string; onChange: (v: string) => void }) {
  return (
    <label className="flex flex-col gap-1 text-sm">
      <span className="font-medium">Your name</span>
      <input
        value={value}
        onChange={(e) => onChange(e.target.value)}
        maxLength={80}
        placeholder="This project has no git user name"
        className="w-full max-w-sm rounded-md border bg-fd-background px-3 py-1.5 text-sm outline-none focus:border-fd-primary"
      />
      <span className="text-xs text-fd-muted-foreground">It goes into the issue as you type it, marked as typed.</span>
    </label>
  );
}
