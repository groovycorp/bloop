import type { ReactNode } from 'react';
import { DocsLayout } from 'fumadocs-ui/layouts/docs';
import { HomeLayout } from 'fumadocs-ui/layouts/home';
import { docsExist, getSource } from '@/lib/source';
import { baseOptions } from '@/lib/layout.shared';

export const dynamic = 'force-dynamic';

export default async function Layout({ children }: { children: ReactNode }) {
  if (!docsExist()) {
    return (
      <HomeLayout {...baseOptions()}>
        <main className="mx-auto w-full max-w-2xl px-4 py-16">
          <h1 className="text-2xl font-semibold">No product docs yet</h1>
          <p className="mt-2 text-fd-muted-foreground">
            Run <code>/bloop:serve</code> to write them. This page shows them the moment they exist.
          </p>
        </main>
      </HomeLayout>
    );
  }
  const source = await getSource();
  return (
    <DocsLayout tree={source.getPageTree()} {...baseOptions()}>
      {children}
    </DocsLayout>
  );
}
