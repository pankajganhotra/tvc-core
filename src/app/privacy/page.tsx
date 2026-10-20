import type { Metadata } from "next";
import Link from "next/link";
import { getApps, getShared } from "@/lib/registry";

export const metadata: Metadata = { title: "Privacy" };

export default function DeveloperPrivacy() {
  const { developer, policy } = getShared();
  const apps = getApps();

  return (
    <article>
      <h1 className="text-3xl font-semibold tracking-tight">Privacy</h1>
      <p className="mt-2 text-sm text-muted">{developer.displayName} · Effective {policy.effectiveDate}</p>
      <div className="policy mt-6 max-w-2xl">
        <p>
          This website ({developer.domain}) does not use cookies for tracking and does not collect personal
          information beyond standard server logs kept briefly for security. Each app has its own privacy policy:
        </p>
        <ul>
          {apps.map((a) => (
            <li key={a.slug}>
              <Link href={`/apps/${a.slug}/privacy`}>{a.name}</Link>
            </li>
          ))}
        </ul>
        <p>
          Questions: <a href={`mailto:${developer.supportEmail}`}>{developer.supportEmail}</a>
        </p>
      </div>
    </article>
  );
}
