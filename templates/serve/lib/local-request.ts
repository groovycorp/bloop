const LOCAL_HOST = /^(127\.0\.0\.1|localhost|\[::1\])(:\d+)?$/;

export const ISSUE_ID = /^[A-Za-z0-9][A-Za-z0-9._-]*$/;

// The routes that write into the project accept only a page this app served:
// the Host check stops DNS rebinding, the Origin check stops other sites' forms.
export function fromThisApp(req: Request) {
  const host = req.headers.get('host') ?? '';
  const origin = req.headers.get('origin');
  if (!LOCAL_HOST.test(host) || !origin) return false;
  try {
    return new URL(origin).host === host;
  } catch {
    return false;
  }
}
