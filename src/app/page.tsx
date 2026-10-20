import Link from "next/link";
import { AppIcon } from "@/components/app-icon";
import { Wordmark } from "@/components/wordmark";
import { engagements, founder, process, proof, services, work } from "@/content/studio";
import { appUrls, getPublicApps, getShared, playStoreUrl, playTestingUrl } from "@/lib/registry";
import type { App } from "@/lib/schema";

const wrap = "mx-auto w-full max-w-[1200px] px-4 sm:px-8";
const h2 = "font-display text-[clamp(2rem,4.2vw,3.25rem)] font-bold leading-[1.02] tracking-[-0.03em]";

const STAGE: Record<App["status"], { label: string; tone: string }> = {
  idea: { label: "In design", tone: "bg-line text-muted" },
  development: { label: "In development", tone: "bg-line text-muted" },
  internal: { label: "Internal testing", tone: "bg-accent/10 text-accent" },
  closed: { label: "Closed testing", tone: "bg-accent/10 text-accent" },
  open: { label: "Open testing", tone: "bg-accent/10 text-accent" },
  production: { label: "Live on Google Play", tone: "bg-ok/15 text-ok" },
  suspended: { label: "Paused", tone: "bg-line text-muted" },
  archived: { label: "Retired", tone: "bg-line text-muted" },
};
const ORDER: App["status"][] = ["production", "open", "closed", "internal", "development", "idea", "suspended"];

export default function Home() {
  const { developer, testers } = getShared();
  const mail = (subject: string) => `mailto:${developer.supportEmail}?subject=${encodeURIComponent(subject)}`;
  const apps = [...getPublicApps()].sort((a, b) => ORDER.indexOf(a.status) - ORDER.indexOf(b.status));
  const chips = [
    { value: proof[0].value, label: "years shipping", pos: "lg:left-0 lg:top-10" },
    { value: proof[1].value, label: "client products", pos: "lg:right-0 lg:top-4" },
    { value: String(apps.length), label: "apps in our studio", pos: "lg:left-6 lg:bottom-8" },
    { value: proof[2].value, label: "uptime we own", pos: "lg:right-8 lg:bottom-14" },
  ];

  return (
    <>
      <header className="sticky top-0 z-30 border-b border-line/60 bg-background/80 backdrop-blur-lg">
        <nav className={`${wrap} flex items-center justify-between py-4`}>
          <Wordmark />
          <div className="flex items-center gap-1 text-sm sm:gap-7">
            <a href="#services" className="hidden text-muted hover:text-foreground md:inline">Services</a>
            <a href="#work" className="hidden text-muted hover:text-foreground md:inline">Work</a>
            <a href="#apps" className="hidden text-muted hover:text-foreground md:inline">Apps</a>
            <a href="#engage" className="hidden text-muted hover:text-foreground md:inline">Pricing</a>
            <a href={mail("New project")} className="rounded-full bg-foreground px-4 py-2 font-medium text-background hover:bg-accent">
              Start a project
            </a>
          </div>
        </nav>
      </header>

      <main>
        {/* Hero */}
        <section className="relative overflow-hidden">
          <div
            aria-hidden
            className="pointer-events-none absolute inset-0 opacity-70 [background-image:linear-gradient(var(--line)_1px,transparent_1px),linear-gradient(90deg,var(--line)_1px,transparent_1px)] [background-size:52px_52px] [mask-image:radial-gradient(ellipse_at_center,black_20%,transparent_72%)]"
          />
          <div className={`${wrap} relative py-24 sm:py-32`}>
            <div className="relative mx-auto max-w-[920px] text-center">
              <span className="inline-flex items-center gap-2 rounded-full border border-line bg-card px-3 py-1.5 text-sm text-muted">
                <span className="live-dot inline-block size-2 rounded-full bg-ok" />
                Available for select projects
              </span>
              <h1 className="mx-auto mt-7 max-w-[15ch] font-display text-[clamp(2.75rem,7vw,5.75rem)] font-bold leading-[0.98] tracking-[-0.04em]">
                Software products, built and shipped end to end.
              </h1>
              <p className="mx-auto mt-6 max-w-[58ch] text-lg leading-8 text-muted">
                TVC is an independent product studio led by {founder.name}, a {founder.role.toLowerCase()} with{" "}
                {founder.years}+ years in production. We build web platforms, realtime systems and mobile apps for
                founders — and ship our own apps on the same pipeline.
              </p>
              <div className="mt-9 flex flex-wrap justify-center gap-3">
                <a href={mail("New project")} className="rounded-full bg-accent px-6 py-3 font-medium text-white hover:bg-foreground">
                  Start a project
                </a>
                <a href="#work" className="rounded-full border border-foreground/15 bg-card px-6 py-3 font-medium hover:border-foreground">
                  See our work
                </a>
              </div>
            </div>
            <ul className="relative mx-auto mt-14 grid max-w-[920px] grid-cols-2 gap-3 sm:grid-cols-4 lg:pointer-events-none lg:absolute lg:inset-x-8 lg:inset-y-16 lg:mt-0 lg:block lg:max-w-none">
              {chips.map((c, i) => (
                <li
                  key={c.label}
                  className={`settle rounded-2xl border border-line bg-card/90 px-4 py-3 text-left shadow-[0_18px_40px_-24px_rgb(15_30_54/0.35)] backdrop-blur lg:absolute ${c.pos}`}
                  style={{ animationDelay: `${250 + i * 120}ms` }}
                >
                  <span className="block font-display text-2xl font-bold tracking-[-0.03em]">{c.value}</span>
                  <span className="text-sm text-muted">{c.label}</span>
                </li>
              ))}
            </ul>
          </div>
        </section>

        {/* Services */}
        <section id="services" className="scroll-mt-20 border-y border-line bg-card py-24">
          <div className={wrap}>
            <div className="grid gap-6 lg:grid-cols-12">
              <h2 className={`${h2} lg:col-span-6`}>What we build with you.</h2>
              <p className="max-w-[46ch] leading-7 text-muted lg:col-span-5 lg:col-start-8 lg:self-end">
                One senior engineer leads every engagement — architecture, code and the release — so nothing gets lost
                between a strategist and a junior team.
              </p>
            </div>
            <ul className="mt-12 grid gap-px overflow-hidden rounded-[28px] border border-line bg-line sm:grid-cols-2 lg:grid-cols-3">
              {services.map((s) => (
                <li key={s.id} className="bg-card p-7">
                  <h3 className="text-lg font-semibold tracking-tight">{s.title}</h3>
                  <p className="mt-1 text-sm font-medium text-accent">{s.tagline}</p>
                  <p className="mt-4 leading-7 text-muted">{s.detail}</p>
                </li>
              ))}
              <li className="flex flex-col justify-between bg-navy p-7 text-navy-text">
                <p className="text-lg font-semibold">Not sure which fits?</p>
                <p className="mt-2 leading-7 text-navy-muted">
                  Send a few lines about the problem. You&rsquo;ll get an honest answer, even if it&rsquo;s &ldquo;not us&rdquo;.
                </p>
                <a href={mail("Which service fits?")} className="mt-6 self-start rounded-full bg-accent px-4 py-2 text-sm font-medium text-white hover:bg-white hover:text-navy">
                  Ask us
                </a>
              </li>
            </ul>
          </div>
        </section>

        {/* Work */}
        <section id="work" className="scroll-mt-20 bg-navy py-24 text-navy-text">
          <div className={wrap}>
            <div className="grid gap-10 lg:grid-cols-12">
              <h2 className={`${h2} lg:col-span-5`}>Products we&rsquo;ve shipped for clients.</h2>
              <dl className="grid grid-cols-2 gap-x-6 gap-y-8 lg:col-span-7">
                {proof.map((p) => (
                  <div key={p.label}>
                    <dt className="sr-only">{p.label}</dt>
                    <dd className="font-display text-5xl font-bold tracking-[-0.04em]">{p.value}</dd>
                    <dd className="mt-1 text-sm text-navy-muted">{p.label}</dd>
                  </div>
                ))}
              </dl>
            </div>
            <ul className="mt-16 border-t border-navy-line">
              {work.map((w) => (
                <li key={w.id} className="grid gap-3 border-b border-navy-line py-6 md:grid-cols-12 md:gap-6">
                  <div className="md:col-span-4">
                    <h3 className="text-lg font-semibold">{w.title}</h3>
                    <p className="text-sm text-navy-muted">{w.sector}, {w.years}</p>
                  </div>
                  <p className="leading-7 text-navy-muted md:col-span-5">{w.outcome}</p>
                  <ul className="flex flex-wrap content-start gap-1.5 md:col-span-3 md:justify-end">
                    {w.stack.map((t) => (
                      <li key={t} className="rounded-full bg-navy-2 px-2.5 py-1 text-xs text-navy-text/80">{t}</li>
                    ))}
                  </ul>
                </li>
              ))}
            </ul>
            <p className="mt-6 text-sm text-navy-muted">Client names are withheld under NDA. References on request.</p>
          </div>
        </section>

        {/* Apps */}
        <section id="apps" className="scroll-mt-20 py-24">
          <div className={wrap}>
            <div className="grid gap-6 lg:grid-cols-12">
              <div className="lg:col-span-7">
                <h2 className={h2}>From our studio.</h2>
                <p className="mt-4 max-w-[52ch] leading-7 text-muted">
                  Apps we design, build and publish ourselves. Each one is signed, listed and released through the same
                  pipeline we set up for clients.
                </p>
              </div>
              <div className="rounded-[24px] bg-navy p-6 text-navy-text lg:col-span-5">
                <p className="text-lg font-semibold">Try our apps before anyone else</p>
                <p className="mt-2 text-sm leading-6 text-navy-muted">
                  Join the TVC testers group and we&rsquo;ll add you to the test of every app we put on Google Play.
                </p>
                <a
                  href={testers.joinUrl}
                  className="mt-5 inline-block rounded-full bg-accent px-5 py-2.5 text-sm font-medium text-white hover:bg-white hover:text-navy"
                >
                  Join the TVC testers group
                </a>
              </div>
            </div>

            <ul className="mt-12 grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
              {apps.map((app) => {
                const stage = STAGE[app.status];
                const urls = appUrls(app);
                return (
                  <li key={app.slug} className="flex flex-col rounded-[24px] border border-line bg-card p-6">
                    <div className="flex items-start justify-between gap-3">
                      <AppIcon app={app} size={56} />
                      <span className={`rounded-full px-2.5 py-1 text-xs font-medium ${stage.tone}`}>{stage.label}</span>
                    </div>
                    <h3 className="mt-5 text-xl font-semibold tracking-tight">{app.name}</h3>
                    <p className="mt-1.5 flex-1 leading-7 text-muted">{app.tagline}</p>
                    <div className="mt-5 flex flex-wrap gap-x-5 gap-y-2 text-sm">
                      {app.status === "production" && (
                        <a href={playStoreUrl(app)} className="font-medium text-accent hover:underline">Get it on Google Play</a>
                      )}
                      {["closed", "open"].includes(app.status) && (
                        <a href={playTestingUrl(app)} className="font-medium text-accent hover:underline">Opt in to the test</a>
                      )}
                      {["internal", "development", "idea"].includes(app.status) && (
                        <a href={testers.joinUrl} className="font-medium text-accent hover:underline">
                          {app.status === "internal" ? "Join to test" : "Get notified"}
                        </a>
                      )}
                      <Link href={urls.page} className="hover:text-accent">Details</Link>
                      <Link href={urls.privacy} className="text-muted hover:text-accent">Privacy</Link>
                    </div>
                  </li>
                );
              })}
            </ul>
          </div>
        </section>

        {/* Process */}
        <section id="process" className="border-t border-line bg-card py-24">
          <div className={wrap}>
            <h2 className={`${h2} max-w-[18ch]`}>A small, sharp loop, repeated every week.</h2>
            <ol className="mt-12 grid gap-8 md:grid-cols-4 md:gap-6">
              {process.map((step, i) => (
                <li key={step.title} className="border-t-2 border-foreground pt-5">
                  <span className="text-sm font-semibold text-accent">Step {i + 1}</span>
                  <h3 className="mt-2 text-lg font-semibold tracking-tight">{step.title}</h3>
                  <p className="mt-2 leading-7 text-muted">{step.detail}</p>
                </li>
              ))}
            </ol>
          </div>
        </section>

        {/* Engagements */}
        <section id="engage" className="scroll-mt-20 py-24">
          <div className={wrap}>
            <div className="flex flex-wrap items-end justify-between gap-6">
              <h2 className={`${h2} max-w-[16ch]`}>Pick how we work together.</h2>
              <p className="max-w-[40ch] leading-7 text-muted">Prices are starting points, so you can tell quickly whether we fit.</p>
            </div>
            <ul className="mt-12 grid gap-4 md:grid-cols-3">
              {engagements.map((e, i) => {
                const featured = i === 1;
                return (
                  <li key={e.id} className={`flex flex-col rounded-[24px] p-7 ${featured ? "bg-navy text-navy-text" : "border border-line bg-card"}`}>
                    <div className="flex items-baseline justify-between gap-3">
                      <h3 className="font-display text-2xl font-bold tracking-[-0.03em]">{e.name}</h3>
                      <span className={`text-sm ${featured ? "text-navy-muted" : "text-muted"}`}>{e.cadence}</span>
                    </div>
                    <p className={`mt-3 leading-7 ${featured ? "text-navy-muted" : "text-muted"}`}>{e.bestFor}</p>
                    <ul className="mt-6 flex-1 space-y-2 text-[15px]">
                      {e.includes.map((x) => (
                        <li key={x} className="flex gap-2">
                          <span aria-hidden className="mt-2.5 h-px w-3 shrink-0 bg-current opacity-50" />
                          {x}
                        </li>
                      ))}
                    </ul>
                    <p className="mt-8 text-lg font-semibold">{e.starts}</p>
                    <a
                      href={mail(`${e.name} engagement`)}
                      className={`mt-3 rounded-full px-4 py-2.5 text-center text-sm font-medium ${featured ? "bg-accent text-white hover:bg-white hover:text-navy" : "border border-foreground/15 hover:border-foreground"}`}
                    >
                      Ask about {e.name.toLowerCase()}
                    </a>
                  </li>
                );
              })}
            </ul>
          </div>
        </section>

        {/* Contact */}
        <section id="contact" className="relative overflow-hidden bg-navy text-navy-text">
          <div aria-hidden className="pointer-events-none absolute -bottom-1/2 left-1/2 size-[900px] -translate-x-1/2 rounded-full bg-accent/30 blur-[140px]" />
          <div className={`${wrap} relative py-28 text-center`}>
            <h2 className="mx-auto max-w-[16ch] font-display text-[clamp(2.5rem,6vw,4.75rem)] font-bold leading-[1] tracking-[-0.04em]">
              Have something worth shipping?
            </h2>
            <p className="mx-auto mt-5 max-w-[50ch] text-lg leading-8 text-navy-muted">
              Tell us what you&rsquo;re building and when it needs to be live. We reply within a working day. Based in
              India, working with teams anywhere.
            </p>
            <div className="mt-9 flex flex-wrap items-center justify-center gap-x-8 gap-y-4">
              <a href={mail("New project")} className="rounded-full bg-accent px-6 py-3.5 text-lg font-medium text-white hover:bg-white hover:text-navy">
                Start a project
              </a>
              <a href={`mailto:${developer.supportEmail}`} className="text-lg underline decoration-navy-line underline-offset-8 hover:decoration-accent">
                {developer.supportEmail}
              </a>
            </div>
          </div>
        </section>
      </main>

      <footer className="bg-navy text-navy-muted">
        <div className={`${wrap} flex flex-wrap items-center justify-between gap-4 border-t border-navy-line py-6 text-sm`}>
          <Wordmark invert />
          <div className="flex flex-wrap gap-x-6 gap-y-2">
            <Link href="/privacy" className="hover:text-navy-text">Privacy</Link>
            <a href={testers.joinUrl} className="hover:text-navy-text">Testers group</a>
            <span>© {new Date().getFullYear()} {developer.displayName}</span>
          </div>
        </div>
      </footer>
    </>
  );
}
