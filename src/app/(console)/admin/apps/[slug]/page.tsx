import type { Metadata } from "next";
import { notFound } from "next/navigation";
import Link from "next/link";
import { AppIcon, STATUS_LABEL } from "@/components/app-icon";
import { appUrls, getApp, getApps, getKpis, getReleases, onPlay, playStoreUrl, readiness, supportEmail } from "@/lib/registry";
import { Card, Field, Pill, TRACK_LABEL, day, num, pct, pullProblem, stamp, tone, toneClass } from "../../ui";

export const dynamicParams = false;
export const generateStaticParams = () => getApps().map((a) => ({ slug: a.slug }));

export async function generateMetadata({ params }: PageProps<"/admin/apps/[slug]">): Promise<Metadata> {
  return { title: `${getApp((await params).slug)?.name} · Apps console` };
}

// The screen's question: what state is this app's latest build in, and what's left before the next one?
export default async function AdminAppPage({ params }: PageProps<"/admin/apps/[slug]">) {
  const app = getApp((await params).slug);
  if (!app) notFound();
  const kpis = getKpis(app.slug);
  const releases = getReleases(app.slug).slice().reverse();
  const last = releases[0];
  const checks = readiness(app);
  const ready = checks.filter((c) => c.ok).length;
  const urls = appUrls(app);
  const s = app.slug;
  const problem = kpis?.errors.length ? pullProblem(kpis.errors[0]) : undefined;
  const t = app.kpiTargets;

  const vitals: { label: string; value?: string; target: string; tone?: "ok" | "bad" }[] = [
    { label: "Rating", value: kpis?.reviews?.average?.toFixed(2), target: `${t.rating.toFixed(1)} or more`, tone: tone(app, kpis, "rating") },
    { label: "Crash rate", value: kpis?.vitals ? pct(kpis.vitals.crashRate) : undefined, target: `${pct(t.crashRate)} or less`, tone: tone(app, kpis, "crashRate") },
    { label: "ANR rate", value: kpis?.vitals ? pct(kpis.vitals.anrRate) : undefined, target: `${pct(t.anrRate)} or less`, tone: tone(app, kpis, "anrRate") },
    { label: "Active devices", value: kpis?.installs ? num(kpis.installs.activeDevices) : undefined, target: kpis?.installs?.month ?? "this month" },
  ];

  return (
    <>
      <div className="flex flex-wrap items-start justify-between gap-4">
        <div className="flex items-start gap-4">
          <AppIcon app={app} size={48} />
          <div>
            <p className="text-faint">
              <Link href="/admin" className="hover:text-ink">Apps</Link> / {app.name}
            </p>
            <div className="mt-1 flex flex-wrap items-center gap-3">
              <h1 className="text-[24px] leading-8 font-semibold tracking-[-0.01em]">{app.name}</h1>
              <Pill tone={onPlay(app) ? "pos" : app.status === "suspended" ? "neg" : undefined}>{STATUS_LABEL[app.status]}</Pill>
            </div>
            <p className="mt-1 text-muted">
              <span className="font-mono text-[13px]">{app.packageName}</span>
              {last ? ` · build ${last.versionCode} ${last.status} on ${TRACK_LABEL[last.track] ?? last.track}, ${day(last.at)}` : " · no release yet"}
            </p>
          </div>
        </div>
        <div className="flex items-center gap-4">
          <a href={urls.page} className="font-medium text-muted hover:text-ink">Public page</a>
          {onPlay(app) && (
            <a href={playStoreUrl(app)} target="_blank" rel="noopener noreferrer" className="inline-flex h-9 items-center rounded-full bg-ink px-4 whitespace-nowrap font-semibold text-bg transition-transform active:scale-[0.97]">
              Open in Play
            </a>
          )}
        </div>
      </div>

      {/* Vitals: one strip split by dividers, each figure against its own target */}
      <section aria-label="Vitals" className="mt-6 rounded-2xl bg-surface">
        <dl className="grid grid-cols-2 md:grid-cols-4">
          {vitals.map((v, i) => (
            <div key={v.label} className={`p-5 ${i % 2 ? "border-l border-surface-2" : ""} ${i >= 2 ? "border-t border-surface-2 md:border-t-0 md:border-l" : ""}`}>
              <dt className="text-muted">{v.label}</dt>
              <dd className={`mt-1 text-[24px] leading-8 ${v.value ? toneClass(v.tone) : "text-faint"}`}>{v.value ?? "—"}</dd>
              <dd className="text-[12px] text-faint">Target {v.target}</dd>
            </div>
          ))}
        </dl>
        <p className="border-t border-surface-2 px-5 py-3 text-[12px] text-faint">
          {kpis ? `Pulled ${stamp(kpis.fetchedAt)}.` : "Never pulled."}
          {problem && <> Vitals didn&rsquo;t load: {problem.text}.{problem.link && <> <a href={problem.link} target="_blank" rel="noopener noreferrer" className="text-ink underline underline-offset-4">Turn it on</a></>}</>}
          {" "}Refresh with <code>./tvc kpi pull {s}</code>.
        </p>
      </section>

      <div className="mt-4 grid gap-4 lg:grid-cols-[2fr_1fr]">
        <Card
          title="Releases"
          aside={`${releases.length} recorded`}
          footer={releases.length > 0 && <>Next: <code>./tvc release {s} --aab app-release.aab --track {last.track} --commit</code></>}
        >
          {releases.length ? (
            <table className="w-full">
              <thead className="text-[12px] text-faint">
                <tr>
                  <th className="pb-2 text-left font-normal">Date</th>
                  <th className="pb-2 text-left font-normal">Track</th>
                  <th className="pb-2 text-right font-normal">Build</th>
                  <th className="hidden pb-2 pl-6 text-left font-normal sm:table-cell">Notes</th>
                </tr>
              </thead>
              <tbody>
                {releases.slice(0, 8).map((r, i) => (
                  <tr key={`${r.at}-${r.versionCode}-${r.status}-${i}`} className="border-t border-surface-2 align-top">
                    <td className="py-2.5 whitespace-nowrap">{day(r.at)}</td>
                    <td className="py-2.5">
                      <span className="flex flex-wrap items-center gap-2">
                        {TRACK_LABEL[r.track] ?? r.track}
                        {r.status !== "completed" && <Pill>{r.status}</Pill>}
                      </span>
                    </td>
                    <td className="py-2.5 text-right">{r.versionCode}</td>
                    <td className="hidden py-2.5 pl-6 text-muted sm:table-cell">{r.notes || <span className="text-faint">—</span>}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          ) : (
            <ol className="space-y-3">
              <li className="text-muted">No release yet. The first one goes out in three steps:</li>
              {[
                ["Make the upload key", `./tvc keys gen ${s}`],
                ["Check Play access", `./tvc play ${s} check`],
                ["Ship to internal testing", `./tvc release ${s} --aab app-release.aab --commit`],
              ].map(([what, cmd], i) => (
                <li key={cmd} className="grid gap-1 border-t border-surface-2 pt-3 sm:grid-cols-[200px_1fr] sm:gap-4">
                  <span>{i + 1}. {what}</span>
                  <code className="text-[13px] text-muted">{cmd}</code>
                </li>
              ))}
            </ol>
          )}
        </Card>

        <Card title="Ready for Play" aside={`${ready} of ${checks.length}`}>
          <ul>
            {checks.map((c) => (
              <li key={c.label} className="flex items-baseline justify-between gap-4 border-t border-surface-2 py-2 first:border-0">
                <span className={c.ok ? "text-muted" : "text-ink"}>{c.label}</span>
                {c.ok ? <span className="flex-none text-faint">Done</span> : <Pill tone="neg">Missing</Pill>}
              </li>
            ))}
          </ul>
        </Card>
      </div>

      <div className="mt-4 grid gap-4 lg:grid-cols-2">
        <Card title="Play Console URLs" aside="Paste into the listing">
          <dl>
            <Field k="Privacy policy" v={urls.privacy} />
            <Field k="Account deletion" v={app.privacy.accounts ? urls.deleteAccount : ""} />
            <Field k="Website" v={urls.page} />
            <Field k="Support email" v={supportEmail()} />
            <Field k="Store page" v={playStoreUrl(app)} />
            {urls.subdomain && <Field k="Subdomain" v={urls.subdomain} />}
          </dl>
        </Card>
        <Card
          title="Signing"
          aside={app.signing.createdAt ? `Key made ${app.signing.createdAt}` : undefined}
          footer={<>Upload key from <code>./tvc keys gen {s}</code>; the app signing key from Play Console, Test and release, App integrity.</>}
        >
          <dl>
            <Field k="Upload key SHA-256" v={app.signing.uploadKeySha256 ?? ""} mono />
            <Field k="Upload key SHA-1" v={app.signing.uploadKeySha1 ?? ""} mono />
            <Field k="App signing SHA-256" v={app.signing.appSigningKeySha256 ?? ""} mono />
          </dl>
        </Card>
      </div>

      <Card title="Commands" aside="Run from the repo root" className="mt-4">
        <pre className="overflow-x-auto rounded-xl bg-surface-2 p-4 font-mono text-[13px] leading-6">{`./tvc keys gen ${s}                 # upload keystore + fingerprints
./tvc play ${s} check               # verify service-account access
./tvc release ${s} --aab app.aab    # dry run to internal; add --commit
./tvc play ${s} promote --from internal --to alpha --commit
./tvc listing push ${s}             # apps/${s}/listing → Play
./tvc kpi pull ${s}                 # refresh the vitals above`}</pre>
      </Card>
    </>
  );
}
