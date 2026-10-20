import { appUrls, getPublicApps, getShared, hasIcon, playStoreUrl, playTestingUrl } from "@/lib/registry";
import type { App } from "@/lib/schema";

export const dynamic = "force-static";

const STAGE: Record<App["status"], string> = {
  idea: "In design",
  development: "In development",
  internal: "Internal testing",
  closed: "Closed testing",
  open: "Open testing",
  production: "Live on Google Play",
  suspended: "Paused",
  archived: "Retired",
};

// Public feed of studio apps for other sites (e.g. the folio portfolio). Absolute URLs so
// consumers can render icons and links without knowing this site's routing.
export function GET() {
  const { testers } = getShared();
  const host = process.env.VERCEL_PROJECT_PRODUCTION_URL;
  const base = host ? `https://${host}` : getShared().developer.website;
  const apps = getPublicApps().map((app) => ({
    slug: app.slug,
    name: app.name,
    tagline: app.tagline,
    status: app.status,
    stage: STAGE[app.status],
    iconUrl: hasIcon(app.slug) ? `${base}/app-icons/${app.slug}.png` : null,
    pageUrl: `${base}/apps/${app.slug}`,
    privacyUrl: `${base}/apps/${app.slug}/privacy`,
    playUrl: app.status === "production" ? playStoreUrl(app) : null,
    testUrl: ["closed", "open"].includes(app.status) ? playTestingUrl(app) : testers.joinUrl,
    canonicalPageUrl: appUrls(app).page,
  }));
  return Response.json(
    { testersJoinUrl: testers.joinUrl, apps },
    { headers: { "Access-Control-Allow-Origin": "*", "Cache-Control": "public, max-age=300" } },
  );
}
