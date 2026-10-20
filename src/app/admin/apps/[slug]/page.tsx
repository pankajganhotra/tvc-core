import { notFound } from "next/navigation";
import Link from "next/link";
import { AppIcon, STATUS_LABEL } from "@/components/app-icon";
import {
  appUrls,
  getApp,
  getApps,
  getKpis,
  getReleases,
  playStoreUrl,
  readiness,
  supportEmail,
} from "@/lib/registry";
import { Check, num, pct, Sparkline, Stat, tone } from "../../ui";

export const dynamicParams = false;
export const generateStaticParams = () => getApps().map((a) => ({ slug: a.slug }));

function Row({ k, v }: { k: string; v: string }) {
  return (
    <div className="grid grid-cols-[180px_1fr] gap-3 border-b border-line py-2 text-sm last:border-0">
      <dt className="text-muted">{k}</dt>
      <dd className="break-all font-mono text-xs leading-6">{v || "—"}</dd>
    </div>
  );
}

export default async function AdminAppPage({ params }: PageProps<"/admin/apps/[slug]">) {
  const app = getApp((await params).slug);
  if (!app) notFound();
  const kpis = getKpis(app.slug);
  const releases = getReleases(app.slug).slice(-10).reverse();
  const urls = appUrls(app);
  const s = app.slug;

  return (
    <>
      <Link href="/admin" className="text-sm text-muted hover:text-foreground">← All apps</Link>
      <div className="mt-4 flex items-center gap-4">
        <AppIcon app={app} size={64} />
        <div>
          <h1 className="text-2xl font-semibold tracking-tight">{app.name}</h1>
          <p className="font-mono text-xs text-muted">{app.packageName} · {STATUS_LABEL[app.status]}</p>
        </div>
      </div>

      <section className="mt-8">
        <h2 className="mb-3 text-sm font-medium uppercase tracking-wider text-muted">
          KPIs {kpis && <span className="normal-case">· pulled {kpis.fetchedAt.slice(0, 16).replace("T", " ")}</span>}
        </h2>
        <div className="grid grid-cols-2 gap-3 sm:grid-cols-4">
          <Stat label="Rating (recent)" value={kpis?.reviews?.average?.toFixed(2) ?? "—"} tone={tone(app, kpis, "rating")} />
          <Stat label="Crash rate" value={pct(kpis?.vitals?.crashRate)} tone={tone(app, kpis, "crashRate")} />
          <Stat label="ANR rate" value={pct(kpis?.vitals?.anrRate)} tone={tone(app, kpis, "anrRate")} />
          <Stat label="Active devices" value={num(kpis?.installs?.activeDevices)} />
        </div>
        {kpis?.installs && kpis.installs.series.length > 1 && (
          <div className="mt-3 rounded-xl border border-line bg-card p-4">
            <div className="text-xs uppercase tracking-wider text-muted">Daily user installs · {kpis.installs.month}</div>
            <Sparkline points={kpis.installs.series.map((p) => p.installs)} />
          </div>
        )}
        {kpis?.errors.length ? (
          <ul className="mt-3 text-xs text-bad">{kpis.errors.map((e) => <li key={e}>{e}</li>)}</ul>
        ) : null}
        {!kpis && <p className="text-sm text-muted">No data yet: <code>./tvc kpi pull {s}</code></p>}
      </section>

      <div className="mt-8 grid gap-6 md:grid-cols-2">
        <section>
          <h2 className="mb-3 text-sm font-medium uppercase tracking-wider text-muted">Play Console URLs</h2>
          <dl className="rounded-xl border border-line bg-card px-4">
            <Row k="Privacy policy" v={urls.privacy} />
            <Row k="Account deletion" v={urls.deleteAccount} />
            <Row k="Website" v={urls.page} />
            <Row k="Support email" v={supportEmail()} />
            <Row k="Store page" v={playStoreUrl(app)} />
            {urls.subdomain && <Row k="Subdomain" v={urls.subdomain} />}
          </dl>
        </section>
        <section>
          <h2 className="mb-3 text-sm font-medium uppercase tracking-wider text-muted">Readiness</h2>
          <ul className="space-y-2 rounded-xl border border-line bg-card p-4">
            {readiness(app).map((r) => <Check key={r.label} {...r} />)}
          </ul>
        </section>
        <section>
          <h2 className="mb-3 text-sm font-medium uppercase tracking-wider text-muted">Signing</h2>
          <dl className="rounded-xl border border-line bg-card px-4">
            <Row k="Upload key SHA-256" v={app.signing.uploadKeySha256 ?? ""} />
            <Row k="Upload key SHA-1" v={app.signing.uploadKeySha1 ?? ""} />
            <Row k="App signing SHA-256" v={app.signing.appSigningKeySha256 ?? ""} />
            <Row k="Created" v={app.signing.createdAt ?? ""} />
          </dl>
        </section>
        <section>
          <h2 className="mb-3 text-sm font-medium uppercase tracking-wider text-muted">Releases</h2>
          <ul className="rounded-xl border border-line bg-card p-4 text-sm">
            {releases.map((r) => (
              <li key={`${r.at}-${r.versionCode}`} className="flex justify-between border-b border-line py-1.5 font-mono text-xs last:border-0">
                <span>{r.track} · v{r.versionCode} · {r.status}</span>
                <span className="text-muted">{r.at.slice(0, 10)}</span>
              </li>
            ))}
            {releases.length === 0 && <li className="text-muted">None recorded yet.</li>}
          </ul>
        </section>
      </div>

      <section className="mt-8">
        <h2 className="mb-3 text-sm font-medium uppercase tracking-wider text-muted">Commands</h2>
        <pre className="overflow-x-auto rounded-xl border border-line bg-card p-4 font-mono text-xs leading-6">{`./tvc keys gen ${s}                 # upload keystore + fingerprints
./tvc play ${s} check               # verify service-account access
./tvc release ${s} --aab app.aab    # dry run to ${"internal"}; add --commit
./tvc play ${s} promote --from internal --to alpha --commit
./tvc listing push ${s}             # apps/${s}/listing → Play
./tvc kpi pull ${s}                 # refresh this dashboard`}</pre>
      </section>
    </>
  );
}
