import { NextResponse, type NextRequest } from "next/server";

const ROOT_DOMAIN = process.env.ROOT_DOMAIN ?? "thevibecoder.co.in";
// portal is the folio project's own domain; the rest are never app slugs.
const RESERVED_SUBDOMAINS = new Set(["www", "admin", "api", "portal"]);
// Files and framework paths are served as they are on every host, so an app subdomain still gets its icons and chunks.
const PASSTHROUGH = /^\/(?:_next|api)\/|\.[a-z0-9]+$/i;

function safeEqual(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  return diff === 0;
}

function authorized(req: NextRequest): boolean {
  const user = process.env.ADMIN_USER ?? "tvc";
  const pass = process.env.ADMIN_PASSWORD;
  if (!pass) return process.env.NODE_ENV === "development";
  const header = req.headers.get("authorization") ?? "";
  if (!header.startsWith("Basic ")) return false;
  return safeEqual(atob(header.slice(6)), `${user}:${pass}`);
}

export function proxy(req: NextRequest) {
  const { pathname } = req.nextUrl;

  if (pathname.startsWith("/admin")) {
    if (!authorized(req)) {
      return new NextResponse("Authentication required", {
        status: 401,
        headers: { "WWW-Authenticate": 'Basic realm="TVC admin"' },
      });
    }
    return NextResponse.next();
  }

  // <slug>.thevibecoder.co.in serves that app's pages. Apps with their own Vercel project
  // have the subdomain attached there instead, so requests never reach this rewrite.
  const host = (req.headers.get("host") ?? "").split(":")[0];
  if (host.endsWith(`.${ROOT_DOMAIN}`)) {
    const sub = host.slice(0, -(ROOT_DOMAIN.length + 1));
    if (sub && !sub.includes(".") && !RESERVED_SUBDOMAINS.has(sub) && !pathname.startsWith("/apps/") && !PASSTHROUGH.test(pathname)) {
      const url = req.nextUrl.clone();
      url.pathname = `/apps/${sub}${pathname === "/" ? "" : pathname}`;
      return NextResponse.rewrite(url);
    }
  }
  return NextResponse.next();
}

export const config = {
  matcher: ["/((?!_next/static|_next/image|favicon.ico|sitemap.xml|robots.txt|app-ads.txt|\\.well-known).*)"],
};
