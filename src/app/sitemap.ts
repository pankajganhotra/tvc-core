import type { MetadataRoute } from "next";
import { appUrls, getPublicApps, getShared } from "@/lib/registry";

export default function sitemap(): MetadataRoute.Sitemap {
  const { website } = getShared().developer;
  return [
    { url: website },
    { url: `${website}/privacy` },
    ...getPublicApps().flatMap((a) => {
      const u = appUrls(a);
      return [u.page, u.privacy, u.terms, u.deleteAccount, u.support].map((url) => ({ url }));
    }),
  ];
}
