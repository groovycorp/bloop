import type { BaseLayoutProps } from 'fumadocs-ui/layouts/shared';

export function baseOptions(): BaseLayoutProps {
  return {
    nav: { title: process.env.BLOOP_TITLE ?? 'bloop' },
    links: [
      { text: 'Docs', url: '/docs', active: 'nested-url' },
      { text: 'Board', url: '/board' },
      { text: 'Q&A', url: '/qa' },
    ],
  };
}
