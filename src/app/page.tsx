import Link from "next/link";
import { AppIcon, STATUS_LABEL } from "@/components/app-icon";
import { DeckRail } from "@/components/home/deck-rail";
import { ReleaseBoard } from "@/components/home/release-board";
import { Wordmark } from "@/components/wordmark";
import { engagements, founder, process, proof, services, work } from "@/content/studio";
import { appUrls, getPublicApps, getShared, playStoreUrl } from "@/lib/registry";

const SLIDES = [
  { id: "studio", label: "Studio" },
  { id: "apps", label: "Our apps" },
  { id: "services", label: "Services" },
  { id: "work", label: "Client work" },
  { id: "process", label: "Process" },
  { id: "engage", label: "Engage" },
  { id: "contact", label: "Contact" },
];

const wrap = "mx-auto w-full max-w-[1200px] px-4 sm:px-8";
const h2 = "font-display text-[clamp(2.25rem,5vw,4rem)] font-bold leading-[0.95] tracking-[-0.035em] [font-stretch:85%]";

export default function Home() {
  const { developer } = getShared();
  const mail = (subject: string) => `mailto:${developer.supportEmail}?subject=${encodeURIComponent(subject)}`;
  const released = getPublicApps().filter((a) => ["internal", "closed", "open", "production"].includes(a.status));
  const inLab = getPublicApps().filter((a) => a.status === "idea" || a.status === "development").length;
  const newest = released[0];

  return (
    <div className="deck">
      <DeckRail slides={SLIDES} />

      <header className="absolute inset-x-0 top-0 z-30">
        <nav className={`${wrap} flex items-center justify-between py-5`}>
          <Wordmark />
          <div className="flex items-center gap-1 text-sm sm:gap-6">
            <a href="#apps" className="hidden text-muted hover:text-foreground sm:inline">Apps</a>
            <a href="#services" className="hidden text-muted hover:text-foreground sm:inline">Services</a>
            <a href="#work" className="hidden text-muted hover:text-foreground sm:inline">Work</a>
            <a href={mail("New project")} className="rounded-full bg-foreground px-4 py-2 font-medium text-background hover:bg-accent">
              Start a project
            </a>
          </div>
        </nav>
      </header>

      {/* 1 — Studio */}
      <section id="studio" className="slide relative flex items-center overflow-hidden pb-16 pt-28">
        <div
          aria-hidden
          className="pointer-events-none absolute inset-0 [background-image:linear-gradient(var(--line)_1px,transparent_1px),linear-gradient(90deg,var(--line)_1px,transparent_1px)] [background-size:56px_56px] [mask-image:radial-gradient(ellipse_at_70%_40%,black,transparent_70%)] opacity-60"
        />
        <div className={`${wrap} relative grid items-center gap-12 lg:grid-cols-12`}>
          <div className="lg:col-span-6">
            {newest && (
              <Link
                href={`/apps/${newest.slug}`}
                className="inline-flex items-center gap-2 rounded-full border border-line bg-card px-3 py-1.5 text-sm hover:border-accent"
              >
                <span className="live-dot inline-block size-2 shrink-0 rounded-full bg-ok" />
                {newest.name} is in {STATUS_LABEL[newest.status].toLowerCase()} on Google Play
              </Link>
            )}
            <h1 className="mt-6 font-display text-[clamp(3rem,8vw,6.75rem)] font-extrabold leading-[0.92] tracking-[-0.03em] [font-stretch:88%]">
              An app studio that ships.
            </h1>
            <p className="mt-6 max-w-[52ch] text-lg leading-8 text-muted">
              TVC is {founder.name}&rsquo;s independent studio. We build our own mobile apps, and engineer products end
              to end for founders who need one senior team that can ship across the stack.
            </p>
            <div className="mt-8 flex flex-wrap gap-3">
              <a href={mail("New project")} className="rounded-full bg-accent px-5 py-3 font-medium text-white hover:bg-foreground">
                Start a project
              </a>
              <a href="#apps" className="rounded-full border border-foreground/20 px-5 py-3 font-medium hover:border-foreground">
                See our apps
              </a>
            </div>
          </div>
          <div className="lg:col-span-6">
            <ReleaseBoard />
          </div>
        </div>
      </section>

      {/* 2 — Our apps */}
      <section id="apps" className="slide flex items-center border-t border-line bg-card py-24">
        <div className={`${wrap} grid gap-12 lg:grid-cols-12`}>
          <div className="lg:col-span-5">
            <h2 className={h2}>Our own apps.</h2>
            <p className="mt-5 max-w-[42ch] leading-7 text-muted">
              Built, signed, listed and released through the same pipeline we set up for clients — so every process we
              sell, we use on ourselves first.
            </p>
          </div>
          <ul className="grid gap-4 lg:col-span-7">
            {released.map((app) => {
              const urls = appUrls(app);
              const onPlay = ["open", "production"].includes(app.status);
              return (
                <li key={app.slug} className="rounded-[24px] border border-line bg-background p-6 sm:p-8">
                  <div className="flex items-start gap-5">
                    <AppIcon app={app} size={72} />
                    <div className="min-w-0 flex-1">
                      <div className="flex flex-wrap items-baseline justify-between gap-2">
                        <h3 className="font-display text-3xl font-bold tracking-[-0.03em]">{app.name}</h3>
                        <span className="text-sm text-muted">{STATUS_LABEL[app.status]}</span>
                      </div>
                      <p className="mt-2 max-w-[56ch] leading-7 text-muted">{app.tagline}</p>
                    </div>
                  </div>
                  <div className="mt-6 flex flex-wrap gap-x-6 gap-y-2 text-sm">
                    {onPlay ? (
                      <a href={playStoreUrl(app)} className="font-medium text-accent hover:underline">Get it on Google Play</a>
                    ) : (
                      <a href={mail(`Test ${app.name}`)} className="font-medium text-accent hover:underline">Join the test</a>
                    )}
                    <Link href={urls.page} className="hover:text-accent">About the app</Link>
                    <Link href={urls.privacy} className="text-muted hover:text-accent">Privacy</Link>
                  </div>
                </li>
              );
            })}
            {inLab > 0 && (
              <li className="flex items-center justify-between gap-4 rounded-[24px] border border-dashed border-line p-6 sm:px-8">
                <p className="text-muted">
                  {inLab} more {inLab === 1 ? "app is" : "apps are"} in the lab. They appear here once they reach testing.
                </p>
                <a href={mail("Early access")} className="shrink-0 text-sm font-medium text-accent hover:underline">
                  Get early access
                </a>
              </li>
            )}
          </ul>
        </div>
      </section>

      {/* 3 — Services */}
      <section id="services" className="slide flex items-center py-24">
        <div className={`${wrap} grid gap-12 lg:grid-cols-12`}>
          <div className="lg:col-span-5">
            <h2 className={h2}>What we build for you.</h2>
            <p className="mt-5 max-w-[42ch] leading-7 text-muted">
              One senior engineer leads every engagement — architecture, code and the release. You don&rsquo;t get passed
              down a chain.
            </p>
          </div>
          <dl className="divide-y divide-line border-y border-line lg:col-span-7">
            {services.map((s) => (
              <div key={s.id} className="grid gap-2 py-6 sm:grid-cols-[1fr_1.2fr] sm:gap-8">
                <dt>
                  <span className="block text-xl font-semibold tracking-tight">{s.title}</span>
                  <span className="mt-1 block text-sm text-muted">{s.tagline}</span>
                </dt>
                <dd className="leading-7 text-muted">{s.detail}</dd>
              </div>
            ))}
          </dl>
        </div>
      </section>

      {/* 4 — Client work */}
      <section id="work" className="slide flex items-center bg-navy py-24 text-navy-text">
        <div className={wrap}>
          <div className="grid gap-10 lg:grid-cols-12">
            <h2 className={`${h2} lg:col-span-5`}>Products we&rsquo;ve shipped for others.</h2>
            <dl className="grid grid-cols-2 gap-x-6 gap-y-8 lg:col-span-7">
              {proof.map((p) => (
                <div key={p.label}>
                  <dt className="sr-only">{p.label}</dt>
                  <dd className="font-display text-5xl font-bold tracking-[-0.04em] [font-stretch:85%]">{p.value}</dd>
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
                  <p className="text-sm text-navy-muted">
                    {w.sector}, {w.years}
                  </p>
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

      {/* 5 — Process */}
      <section id="process" className="slide flex items-center py-24">
        <div className={wrap}>
          <h2 className={`${h2} max-w-[14ch]`}>A small, sharp loop, repeated weekly.</h2>
          <ol className="mt-14 grid gap-10 md:grid-cols-4 md:gap-6">
            {process.map((step, i) => (
              <li key={step.title} className="relative border-t-2 border-foreground pt-5">
                <span className="font-display text-sm font-bold text-accent">Step {i + 1}</span>
                <h3 className="mt-2 text-xl font-semibold tracking-tight">{step.title}</h3>
                <p className="mt-2 leading-7 text-muted">{step.detail}</p>
              </li>
            ))}
          </ol>
        </div>
      </section>

      {/* 6 — Engage */}
      <section id="engage" className="slide flex items-center border-t border-line bg-card py-24">
        <div className={wrap}>
          <div className="flex flex-wrap items-end justify-between gap-6">
            <h2 className={`${h2} max-w-[16ch]`}>Pick how we work together.</h2>
            <p className="max-w-[40ch] leading-7 text-muted">Prices are starting points so you can tell quickly whether we fit.</p>
          </div>
          <ul className="mt-12 grid gap-4 md:grid-cols-3">
            {engagements.map((e, i) => (
              <li
                key={e.id}
                className={`flex flex-col rounded-[24px] p-7 ${i === 1 ? "bg-navy text-navy-text" : "border border-line bg-background"}`}
              >
                <div className="flex items-baseline justify-between gap-3">
                  <h3 className="font-display text-3xl font-bold tracking-[-0.03em]">{e.name}</h3>
                  <span className={`text-sm ${i === 1 ? "text-navy-muted" : "text-muted"}`}>{e.cadence}</span>
                </div>
                <p className={`mt-3 leading-7 ${i === 1 ? "text-navy-muted" : "text-muted"}`}>{e.bestFor}</p>
                <ul className="mt-6 flex-1 space-y-2 text-[15px]">
                  {e.includes.map((x) => (
                    <li key={x} className="flex gap-2">
                      <span aria-hidden className="mt-2.5 h-px w-3 shrink-0 bg-current opacity-50" />
                      {x}
                    </li>
                  ))}
                </ul>
                <div className="mt-8 flex flex-col gap-3">
                  <span className="text-lg font-semibold">{e.starts}</span>
                  <a
                    href={mail(`${e.name} engagement`)}
                    className={`rounded-full px-4 py-2.5 text-center text-sm font-medium ${i === 1 ? "bg-accent text-white hover:bg-white hover:text-navy" : "border border-foreground/20 hover:border-foreground"}`}
                  >
                    Ask about {e.name.toLowerCase()}
                  </a>
                </div>
              </li>
            ))}
          </ul>
        </div>
      </section>

      {/* 7 — Contact */}
      <section id="contact" className="slide relative flex flex-col overflow-hidden bg-navy text-navy-text">
        <div
          aria-hidden
          className="pointer-events-none absolute -bottom-1/3 left-1/2 size-[900px] -translate-x-1/2 rounded-full bg-accent/30 blur-[140px]"
        />
        <div className={`${wrap} relative flex flex-1 flex-col justify-center py-24`}>
          <h2 className="font-display text-[clamp(3rem,8.5vw,7.5rem)] font-extrabold leading-[0.92] tracking-[-0.03em] [font-stretch:88%]">
            Have something worth shipping?
          </h2>
          <p className="mt-6 max-w-[50ch] text-lg leading-8 text-navy-muted">
            Tell us what you&rsquo;re building and when it needs to be live. We reply within a working day. Based in
            India, working with teams anywhere.
          </p>
          <div className="mt-10 flex flex-wrap items-center gap-x-8 gap-y-4">
            <a href={mail("New project")} className="rounded-full bg-accent px-6 py-3.5 text-lg font-medium text-white hover:bg-white hover:text-navy">
              Start a project
            </a>
            <a href={`mailto:${developer.supportEmail}`} className="text-lg underline decoration-navy-line underline-offset-8 hover:decoration-accent">
              {developer.supportEmail}
            </a>
          </div>
        </div>
        <footer className={`${wrap} relative flex flex-wrap items-center justify-between gap-4 border-t border-navy-line py-6 text-sm text-navy-muted`}>
          <Wordmark invert />
          <div className="flex flex-wrap gap-x-6 gap-y-2">
            <Link href="/privacy" className="hover:text-navy-text">Privacy</Link>
            {released.map((a) => (
              <Link key={a.slug} href={`/apps/${a.slug}/support`} className="hover:text-navy-text">
                {a.name} support
              </Link>
            ))}
            <span>© {new Date().getFullYear()} {developer.displayName}</span>
          </div>
        </footer>
      </section>
    </div>
  );
}
