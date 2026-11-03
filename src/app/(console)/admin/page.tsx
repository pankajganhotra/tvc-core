import type { Metadata } from "next";
import Link from "next/link";
import { AppIcon, STATUS_LABEL } from "@/components/app-icon";
import { getApps, getKpis, getReleases, readiness } from "@/lib/registry";
import { Card, LADDER, Pill, day, latestByTrack, num, pct, pullProblem, rung, stamp, tone, toneClass } from "./ui";

export const metadata: Metadata = { title: "Apps console" };

// The screen's question: which app needs me next? The ladder answers where each one is on Play;
// "Needs doing" answers what is stopping it; vitals say whether what's out there is healthy.
export default function AdminPage() {
  const rows = getApps().map((app) => {
    const releases = getReleases(app.slug);
    return { app, kpis: getKpis(app.slug), releases, onTrack: latestByTrack(releases), gaps: readiness(app).filter((r) => !r.ok) };
  });
  const onPlay = rows.filter((r) => rung(r.app) >= 1);
  const lastPull = rows.map((r) => r.kpis?.fetchedAt).filter(Boolean).sort().at(-1);
  const failed = rows.filter((r) => r.kpis?.errors.length);
  const problem = failed[0] && pullProblem(failed[0].kpis!.errors[0]);
  const todo = [
    ...failed.map((r) => ({ app: r.app, what: `Vitals didn't load: ${pullProblem(r.kpis!.errors[0]).text}` })),
    ...rows.flatMap((r) => r.gaps.map((g) => ({ app: r.app, what: `not done: ${g.label}` }))),
  ];
  const counts = LADDER.map((l) => ({ label: l.label, n: rows.filter((r) => r.app.status === l.status).length })).filter((c) => c.n);

  return (
    <>
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div>
          <p className="text-faint">TVC · Google Play</p>
          <h1 className="mt-1 text-[24px] leading-8 font-semibold tracking-[-0.01em]">Apps</h1>
          <p className="mt-1 text-muted">
            {rows.length} apps: {counts.map((c) => `${c.n} ${c.label.toLowerCase()}`).join(", ")}.
            {problem && ` Vitals didn't load for ${failed.map((r) => r.app.name).join(" and ")}: ${problem.text}.`}
          </p>
        </div>
        <div className="flex flex-wrap items-center gap-4">
          {lastPull && <span className="text-faint">KPIs pulled {stamp(lastPull)}</span>}
          {problem?.link && (
            <a href={problem.link} target="_blank" rel="noopener noreferrer" className="inline-flex h-9 items-center rounded-full bg-ink px-4 whitespace-nowrap font-semibold text-bg transition-transform active:scale-[0.97]">
              Turn on the Reporting API
            </a>
          )}
        </div>
      </div>

      {/* Where each app is on Play: the furthest track in green, earlier tracks with their last build */}
      <Card title="On Google Play" aside={`${onPlay.length} of ${rows.length} on a track`} className="mt-6">
        <div role="table" aria-label="Apps by Play track">
          <div role="row" className="hidden grid-cols-[minmax(200px,1.4fr)_repeat(5,1fr)] gap-4 pb-2 text-[12px] text-faint md:grid">
            <span role="columnheader">App</span>
            {LADDER.map((l) => (
              <span role="columnheader" key={l.status}>{l.label}</span>
            ))}
          </div>
          {rows.map(({ app, onTrack }) => {
            const at = rung(app);
            return (
              <div role="row" key={app.slug} className="grid grid-cols-[1fr_auto] items-center gap-x-4 gap-y-1 border-t border-surface-2 py-3 md:grid-cols-[minmax(200px,1.4fr)_repeat(5,1fr)]">
                <Link role="cell" href={`/admin/apps/${app.slug}`} className="flex min-w-0 items-center gap-3 hover:text-ink">
                  <AppIcon app={app} size={32} />
                  <span className="min-w-0">
                    <span className="block truncate font-medium">{app.name}</span>
                    <span className="block truncate font-mono text-[12px] text-faint">{app.packageName}</span>
                  </span>
                </Link>
                <span className="text-right md:hidden"><Pill tone={at >= 1 ? "pos" : undefined}>{STATUS_LABEL[app.status]}</Pill></span>
                {LADDER.map((l, i) => {
                  const r = l.track ? onTrack[l.track] : undefined;
                  const here = i === at;
                  return (
                    <span role="cell" key={l.status} className="hidden flex-col justify-center md:flex">
                      {here ? (
                        <span className="flex items-center gap-2 font-medium text-ink">
                          {/* the app's furthest track: the screen's one data hue */}
                          <span aria-hidden className="size-2 flex-none rounded-full bg-data" />
                          {r ? `Build ${r.versionCode}` : STATUS_LABEL[app.status]}
                        </span>
                      ) : r ? (
                        <span className="text-muted">Build {r.versionCode}</span>
                      ) : (
                        <span className="text-faint">—</span>
                      )}
                      {r && <span className={`text-[12px] text-faint ${here ? "pl-4" : ""}`}>{day(r.at)}</span>}
                    </span>
                  );
                })}
              </div>
            );
          })}
        </div>
      </Card>

      <div className="mt-4 grid gap-4 lg:grid-cols-[1fr_1fr]">
        <Card title="Needs doing" aside={`${todo.length} open`} footer={todo.length > 4 && `${todo.length - 4} more on the app pages.`}>
          {todo.length ? (
            <ul>
              {todo.slice(0, 4).map((t, i) => (
                <li key={i} className="flex items-baseline justify-between gap-4 border-t border-surface-2 py-2.5 first:border-0">
                  <span className="min-w-0">
                    <span className="font-medium">{t.app.name}</span> <span className="text-muted">{t.what}</span>
                  </span>
                  <Link href={`/admin/apps/${t.app.slug}`} className="flex-none font-medium text-ink underline-offset-4 hover:underline">
                    Open
                  </Link>
                </li>
              ))}
            </ul>
          ) : (
            <p className="text-muted">Nothing open. Every app passes <code>tvc check</code>.</p>
          )}
        </Card>

        <Card
          title="Vitals against targets"
          aside="Last 28 days"
          footer={
            <>
              A figure turns red when it misses its app&rsquo;s target (<code>kpiTargets</code> in app.json). Refresh with <code>./tvc kpi pull</code>.
            </>
          }
        >
          <table className="w-full">
            <thead className="text-[12px] text-faint">
              <tr>
                <th className="pb-2 text-left font-normal">App</th>
                <th className="pb-2 text-right font-normal">Rating</th>
                <th className="pb-2 text-right font-normal">Crash</th>
                <th className="pb-2 text-right font-normal">ANR</th>
                <th className="pb-2 text-right font-normal">Devices</th>
              </tr>
            </thead>
            <tbody>
              {onPlay.map(({ app, kpis }) => (
                <tr key={app.slug} className="border-t border-surface-2">
                  <td className="py-2.5 font-medium">{app.name}</td>
                  <td className={`py-2.5 text-right ${toneClass(tone(app, kpis, "rating"))}`}>{kpis?.reviews?.average?.toFixed(2) ?? <span className="text-faint">—</span>}</td>
                  <td className={`py-2.5 text-right ${toneClass(tone(app, kpis, "crashRate"))}`}>{kpis?.vitals ? pct(kpis.vitals.crashRate) : <span className="text-faint">—</span>}</td>
                  <td className={`py-2.5 text-right ${toneClass(tone(app, kpis, "anrRate"))}`}>{kpis?.vitals ? pct(kpis.vitals.anrRate) : <span className="text-faint">—</span>}</td>
                  <td className="py-2.5 text-right">{kpis?.installs ? num(kpis.installs.activeDevices) : <span className="text-faint">—</span>}</td>
                </tr>
              ))}
            </tbody>
          </table>
        </Card>
      </div>
    </>
  );
}
