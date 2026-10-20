import type { MetadataRoute } from "next";
import { getShared } from "@/lib/registry";

export default function robots(): MetadataRoute.Robots {
  return {
    rules: { userAgent: "*", allow: "/", disallow: "/admin" },
    sitemap: `${getShared().developer.website}/sitemap.xml`,
  };
}
