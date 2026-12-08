import { createMarkdownRenderer, type MarkdownProps } from 'fumadocs-core/content/md';
import { remarkGfm } from 'fumadocs-core/mdx-plugins';
import defaultMdxComponents from 'fumadocs-ui/mdx';
import { Mermaid } from '@/components/mermaid';

interface Node {
  type: string;
  lang?: string | null;
  value?: string;
  children?: Node[];
  data?: { hName?: string; hProperties?: Record<string, unknown> };
}

// A ```mermaid fence becomes a <mermaid chart> element, which the components below draw.
// The type changes too: a code node would come out wrapped in a <pre>.
function remarkMermaid() {
  const walk = (node: Node) => {
    if (node.type === 'code' && node.lang === 'mermaid') {
      node.type = 'mermaid';
      node.data = { hName: 'mermaid', hProperties: { chart: node.value ?? '' } };
      return;
    }
    node.children?.forEach(walk);
  };
  return walk;
}

const { MarkdownServer } = createMarkdownRenderer({ remarkPlugins: [remarkGfm, remarkMermaid] });

const components = {
  ...defaultMdxComponents,
  mermaid: ({ chart }: { chart: string }) => <Mermaid chart={chart} />,
} as MarkdownProps['components'];

export function Markdown({ children }: { children: string }) {
  return <MarkdownServer components={components}>{children}</MarkdownServer>;
}
