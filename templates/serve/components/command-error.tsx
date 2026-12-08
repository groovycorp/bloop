export function CommandError({ what, error }: { what: string; error: string }) {
  return (
    <div className="rounded-lg border border-red-500/40 bg-red-500/10 p-4 text-sm">
      <p className="font-medium">{what} failed</p>
      <pre className="mt-2 whitespace-pre-wrap font-mono text-xs">{error}</pre>
    </div>
  );
}
