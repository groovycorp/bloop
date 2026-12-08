'use client';

import { useRouter } from 'next/navigation';
import { useEffect } from 'react';

// Re-renders the server components in place, so what a person typed survives
export function AutoRefresh({ ms = 5000 }: { ms?: number }) {
  const router = useRouter();
  useEffect(() => {
    const timer = setInterval(() => {
      if (document.visibilityState === 'visible') router.refresh();
    }, ms);
    return () => clearInterval(timer);
  }, [router, ms]);
  return null;
}
