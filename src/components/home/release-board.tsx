import Link from "next/link";
import { AppIcon } from "@/components/app-icon";
import { getPublicApps, getReleases } from "@/lib/registry";
import type { App } from "@/lib/schema";

const TESTING: App["status"][] = ["internal", "closed", "open"];
const STAGE: Partial<Record<App["status"], string>> = { internal: "Internal", closed: "Closed", open: "Open", production: "Live" };

function latestBuild(app: App) {
  const live = getReleases(app.slug).filter((r) => r.status === "completed" || r.status === "inProgress");
  return live.at(-1)?.versionCode;
}

/** The studio's apps by stage, straight from the registry. Unreleased apps stay anonymous. */
export function ReleaseBoard() {
  const apps = getPublicApps();
  const lab = apps.filter((a) => a.status === "idea" || a.status === "development");
  const columns = [
    { id: "lab", title: "In the lab", apps: [] as App[], note: lab.length ? `${lab.length} apps in progress` : "Nothing in progress" },
    { id: "testing", title: "Testing on Play", apps: apps.filter((a) => TESTING.includes(a.status)), note: "" },
    { id: "live", title: "Live", apps: apps.filter((a) => a.status === "production"), note: "First public launch is next" },
  ];

  return (
    <div className="rounded-[28px] border border-line bg-card p-3 shadow-[0_30px_60px_-30px_rgb(15_30_54/0.35)] sm:p-4">
      <div className="flex items-center justify-between px-2 pb-3 pt-1 text-sm">
        <span className="font-medium">Release board</span>
        <span className="text-muted">updated on every deploy</span>
      </div>
      <ol className="grid gap-2 sm:grid-cols-3">
        {columns.map((col, ci) => (
          <li key={col.id} className="flex min-h-44 flex-col rounded-2xl bg-background p-3">
            <h3 className="mb-3 text-[13px] font-medium text-muted">{col.title}</h3>
            <div className="flex flex-1 flex-col gap-2">
              {col.id === "lab" &&
                lab.slice(0, 3).map((_, i) => (
                  <div
                    key={i}
                    className="settle h-11 rounded-xl border border-dashed border-line"
                    style={{ animationDelay: `${120 * i}ms` }}
                    aria-hidden
                  />
                ))}
              {col.apps.map((app, i) => {
                const build = latestBuild(app);
                return (
                  <Link
                    key={app.slug}
                    href={`/apps/${app.slug}`}
                    className="settle flex items-center gap-2.5 rounded-xl bg-card p-2 ring-1 ring-line transition-shadow hover:ring-accent"
                    style={{ animationDelay: `${300 + 160 * ci + 100 * i}ms` }}
                  >
                    <AppIcon app={app} size={36} />
                    <span className="min-w-0">
                      <span className="block truncate text-sm font-semibold">{app.name}</span>
                      <span className="flex items-center gap-1.5 text-xs text-muted">
                        <span className="live-dot inline-block size-1.5 shrink-0 rounded-full bg-ok" />
                        <span className="truncate">{STAGE[app.status]}</span>
                      </span>
                      {build && <span className="block font-mono text-[11px] text-muted">build {build}</span>}
                    </span>
                  </Link>
                );
              })}
              {col.note && col.apps.length === 0 && <p className="mt-auto text-xs leading-5 text-muted">{col.note}</p>}
            </div>
          </li>
        ))}
      </ol>
    </div>
  );
}
