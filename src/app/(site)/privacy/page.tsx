import type { Metadata } from "next";
import Link from "next/link";
import { getApps, getShared } from "@/lib/registry";

export const metadata: Metadata = { title: "Privacy" };

export default function DeveloperPrivacy() {
  const { developer, policy } = getShared();
  const apps = getApps();

  return (
    <article className="grid gap-10 md:grid-cols-12">
      <p className="text-small text-muted md:col-span-3">
        {developer.displayName}. Effective {policy.effectiveDate}.
      </p>
      <div className="md:col-span-8 md:col-start-5">
        <h1 className="font-display text-head leading-[1.02] font-light tracking-[-0.04em]">
          Privacy
        </h1>
        <div className="policy mt-10 max-w-[68ch]">
          <p>
            This website ({developer.domain}) does not use cookies for tracking
            and does not collect personal information beyond standard server
            logs kept briefly for security. Each app has its own privacy policy:
          </p>
          <ul>
            {apps.map((a) => (
              <li key={a.slug}>
                <Link href={`/apps/${a.slug}/privacy`}>{a.name}</Link>
              </li>
            ))}
          </ul>
          <p>
            Questions:{" "}
            <a href={`mailto:${developer.supportEmail}`}>
              {developer.supportEmail}
            </a>
          </p>
        </div>
      </div>
    </article>
  );
}
