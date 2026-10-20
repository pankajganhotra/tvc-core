import { getShared } from "@/lib/registry";

// AdMob verifies app-ads.txt at the root of the developer website listed on Google Play.
export const dynamic = "force-static";

export function GET() {
  const pub = getShared().ads.admobPublisherId.replace(/^ca-app-/, "");
  const body = pub ? `google.com, ${pub}, DIRECT, f08c47fec0942fa0\n` : "# no ad networks configured\n";
  return new Response(body, { headers: { "Content-Type": "text/plain; charset=utf-8" } });
}
