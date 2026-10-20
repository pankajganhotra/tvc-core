import Link from "next/link";
import { AppIcon, STATUS_LABEL } from "@/components/app-icon";
import { getPublicApps, getShared } from "@/lib/registry";

export default function Home() {
  const { developer } = getShared();
  // Only apps already on a Play track are listed; in-development apps still get policy pages.
  const apps = getPublicApps().filter((a) => ["internal", "closed", "open", "production"].includes(a.status));

  return (
    <>
      <section className="py-10">
        <p className="font-mono text-sm text-accent">{developer.displayName}</p>
        <h1 className="mt-3 max-w-2xl text-4xl font-semibold tracking-tight sm:text-5xl">
          Small, useful apps — built with good vibes.
        </h1>
        <p className="mt-4 max-w-xl text-muted">
          {developer.name} is an independent developer making mobile apps. Questions or feedback?{" "}
          <a className="text-accent underline underline-offset-2" href={`mailto:${developer.supportEmail}`}>
            {developer.supportEmail}
          </a>
        </p>
      </section>

      <section id="apps" className="mt-6">
        <h2 className="mb-4 text-sm font-medium uppercase tracking-wider text-muted">Apps</h2>
        {apps.length === 0 ? (
          <p className="rounded-xl border border-dashed border-line p-8 text-center text-muted">
            First apps coming soon.
          </p>
        ) : (
          <ul className="grid gap-3 sm:grid-cols-2">
            {apps.map((app) => (
              <li key={app.slug}>
                <Link
                  href={`/apps/${app.slug}`}
                  className="flex gap-4 rounded-xl border border-line bg-card p-4 transition hover:border-accent"
                >
                  <AppIcon app={app} />
                  <div className="min-w-0">
                    <div className="font-medium">{app.name}</div>
                    <div className="truncate text-sm text-muted">{app.tagline}</div>
                    <div className="mt-1 text-xs text-muted">{STATUS_LABEL[app.status]}</div>
                  </div>
                </Link>
              </li>
            ))}
          </ul>
        )}
      </section>
    </>
  );
}
