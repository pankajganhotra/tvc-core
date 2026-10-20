import fs from "node:fs";
import { getApp, getApps, hasIcon, iconPath } from "@/lib/registry";

export const dynamicParams = false;
export const generateStaticParams = () =>
  getApps().filter((a) => hasIcon(a.slug)).map((a) => ({ slug: a.slug }));

export async function GET(_req: Request, ctx: RouteContext<"/apps/[slug]/icon.png">) {
  const { slug } = await ctx.params;
  if (!getApp(slug) || !hasIcon(slug)) return new Response("Not found", { status: 404 });
  return new Response(fs.readFileSync(iconPath(slug)), {
    headers: { "Content-Type": "image/png", "Cache-Control": "public, max-age=86400" },
  });
}
