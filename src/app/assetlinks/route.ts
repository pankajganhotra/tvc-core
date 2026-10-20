import { getApps } from "@/lib/registry";

// Served at /.well-known/assetlinks.json (see next.config.ts rewrite). Android App Links verify
// against the Play App Signing key, so include it plus the upload key for local/internal builds.
export const dynamic = "force-static";

export function GET() {
  const statements = getApps()
    .filter((a) => a.appLinks)
    .map((a) => ({
      relation: ["delegate_permission/common.handle_all_urls"],
      target: {
        namespace: "android_app",
        package_name: a.packageName,
        sha256_cert_fingerprints: [a.signing.appSigningKeySha256, a.signing.uploadKeySha256].filter(Boolean),
      },
    }));
  return Response.json(statements);
}
