import type { Metadata } from "next";
import Link from "next/link";
import { AppIcon, STATUS_LABEL } from "@/components/app-icon";
import { getApps, getKpis, getReleases, readiness } from "@/lib/registry";
import { num, pct, tone, toneClass } from "./ui";

export const metadata: Metadata = { title: "Admin", robots: { index: false } };

export default function AdminPage() {
  const apps = getApps();
  const rows = apps.map((app) => ({
    app,
    kpis: getKpis(app.slug),
    release: getReleases(app.slug).at(-1),
    ready: readiness(app),
  }));
  const live = apps.filter((a) => a.status === "production").length;

  return (
    <>
      <div className="flex flex-wrap items-end justify-between gap-4">
        <div>
          <h1 className="text-2xl font-semibold tracking-tight">Apps console</h1>
          <p className="text-sm text-muted">
            {apps.length} apps · {live} live · data from the last <code>tvc kpi pull</code> + deploy
          </p>
        </div>
        <code className="rounded-lg border border-line bg-card px-3 py-2 text-xs">./tvc new &lt;slug&gt; --name &quot;App&quot;</code>
      </div>

      <div className="mt-6 overflow-x-auto rounded-xl border border-line bg-card">
        <table className="w-full min-w-[720px] text-left text-sm">
          <thead className="text-xs uppercase tracking-wider text-muted">
            <tr className="border-b border-line">
              <th className="p-3">App</th>
              <th className="p-3">Status</th>
              <th className="p-3">Latest release</th>
              <th className="p-3 text-right">Rating</th>
              <th className="p-3 text-right">Crash</th>
              <th className="p-3 text-right">ANR</th>
              <th className="p-3 text-right">Active devices</th>
              <th className="p-3 text-right">Ready</th>
            </tr>
          </thead>
          <tbody>
            {rows.map(({ app, kpis, release, ready }) => {
              const done = ready.filter((r) => r.ok).length;
              return (
                <tr key={app.slug} className="border-b border-line last:border-0">
                  <td className="p-3">
                    <Link href={`/admin/apps/${app.slug}`} className="flex items-center gap-3 hover:text-accent">
                      <AppIcon app={app} size={32} />
                      <div>
                        <div className="font-medium">{app.name}</div>
                        <div className="font-mono text-xs text-muted">{app.packageName}</div>
                      </div>
                    </Link>
                  </td>
                  <td className="p-3">{STATUS_LABEL[app.status]}</td>
                  <td className="p-3 font-mono text-xs">
                    {release ? `${release.track} · v${release.versionCode}` : "—"}
                  </td>
                  <td className={`p-3 text-right font-mono ${toneClass(tone(app, kpis, "rating"))}`}>
                    {kpis?.reviews?.average?.toFixed(2) ?? "—"}
                  </td>
                  <td className={`p-3 text-right font-mono ${toneClass(tone(app, kpis, "crashRate"))}`}>
                    {pct(kpis?.vitals?.crashRate)}
                  </td>
                  <td className={`p-3 text-right font-mono ${toneClass(tone(app, kpis, "anrRate"))}`}>
                    {pct(kpis?.vitals?.anrRate)}
                  </td>
                  <td className="p-3 text-right font-mono">{num(kpis?.installs?.activeDevices)}</td>
                  <td className={`p-3 text-right font-mono ${done === ready.length ? "text-ok" : "text-bad"}`}>
                    {done}/{ready.length}
                  </td>
                </tr>
              );
            })}
            {rows.length === 0 && (
              <tr>
                <td colSpan={8} className="p-8 text-center text-muted">
                  No apps yet. Run <code>./tvc new my-app --name &quot;My App&quot;</code>.
                </td>
              </tr>
            )}
          </tbody>
        </table>
      </div>
    </>
  );
}
