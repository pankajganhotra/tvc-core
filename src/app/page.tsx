import Link from "next/link";
import { ReleaseBoard, type BoardApp } from "@/components/home/release-board";
import { Reveal } from "@/components/home/reveal";
import { SiteHeader, button, frame } from "@/components/site-chrome";
import { appMedia } from "@/content/media";
import { engagements, founder, processStages, proof, serviceFields, work } from "@/content/studio";
import {
  appUrls,
  getPublicApps,
  getReleases,
  getShared,
  hasIcon,
  isTesting,
  playStoreUrl,
  testPagePath,
} from "@/lib/registry";
import type { App } from "@/lib/schema";

const STAGE: Record<App["status"], string> = {
  idea: "Design",
  development: "Development",
  internal: "Internal testing",
  closed: "Closed testing",
  open: "Open testing",
  production: "Production on Google Play",
  suspended: "A pause",
  archived: "Retirement",
};
const TRACK: Record<string, string> = {
  internal: "Internal testing",
  alpha: "Closed testing",
  beta: "Open testing",
  production: "Production",
};
const ORDER: App["status"][] = ["production", "open", "closed", "internal", "development", "idea", "suspended"];

const dateFmt = new Intl.DateTimeFormat("en-GB", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" });

function boardApps(apps: App[]): BoardApp[] {
  return apps.map((app) => {
    const last = getReleases(app.slug).at(-1);
    const urls = appUrls(app);
    const links: BoardApp["links"] = [];
    if (isTesting(app)) links.push({ label: "Join the test", href: testPagePath(app) });
    if (app.quickInstallUrl) links.push({ label: "Quick install", href: app.quickInstallUrl, external: true });
    if (app.status === "production" || isTesting(app)) links.push({ label: "Google Play", href: playStoreUrl(app), external: true });
    links.push({ label: "About the app", href: urls.page });
    return {
      slug: app.slug,
      name: app.name,
      tagline: app.tagline,
      stage: STAGE[app.status],
      hasIcon: hasIcon(app.slug),
      release: last && {
        track: TRACK[last.track] ?? last.track,
        trackId: last.track,
        versionCode: last.versionCode,
        date: dateFmt.format(new Date(last.at)),
        notes: last.notes ?? "",
      },
      links,
      media: appMedia[app.slug],
    };
  });
}

/** Real screens and reel frames for the hero wall, three columns drifting at different speeds. */
const WALL: { src: string }[][] = [
  [{ src: "/studio/pw-log.jpg" }, { src: "/studio/bw-chloe.jpg" }, { src: "/studio/kr-hop.jpg" }, { src: "/studio/lf-wishlist.jpg" }],
  [{ src: "/studio/bw-leo.jpg" }, { src: "/studio/bb-play.jpg" }, { src: "/studio/pw-progress.jpg" }, { src: "/studio/bw-rooftop.jpg" }],
  [{ src: "/studio/lf-share.jpg" }, { src: "/studio/bw-rose.jpg" }, { src: "/studio/kr-officer.jpg" }, { src: "/studio/pw-today.jpg" }],
];

const CAST = [
  { key: "leo", name: "Leo Hart", line: "Underestimated, always one move ahead." },
  { key: "chloe", name: "Chloe Sterling", line: "Judges you by what you drive." },
  { key: "richard", name: "Richard Vance", line: "The boss who never says thank you." },
  { key: "maya", name: "Maya Brooks", line: "Overlooked, until she isn't." },
  { key: "tyler", name: "Tyler Blake", line: "Rented supercar, borrowed swagger." },
  { key: "rose", name: "Grandma Rose", line: "Sees through everyone. Says so." },
];

export default function Home() {
  const { developer, social } = getShared();
  const mail = (subject: string) => `mailto:${developer.supportEmail}?subject=${encodeURIComponent(subject)}`;
  const apps = [...getPublicApps()].sort((a, b) => ORDER.indexOf(a.status) - ORDER.indexOf(b.status));
  const board = boardApps(apps);
  const onPlay = apps.filter((a) => a.status !== "development" && a.status !== "idea").length;
  const latest = apps
    .flatMap((a) => getReleases(a.slug).map((r) => r.at))
    .sort()
    .at(-1);
  const groups = [
    { name: "One-off, in US dollars", items: engagements.filter((e) => e.id === "sprint") },
    { name: "Monthly, in US dollars", items: engagements.filter((e) => e.id !== "sprint") },
  ];
  const price = (starts: string) => starts.replace(/^from \$/, "from ").replace(/k\b/, ",000").replace("4.5,000", "4,500");

  const lines = [
    {
      id: "apps",
      color: "bg-[var(--line-apps)]",
      title: "Apps",
      body: `${apps.length} Android apps of our own, from a brick breaker to a calorie tracker that reads Indian thalis.`,
      href: "#apps",
      cta: "See every app",
      img: "/studio/pw-log.jpg",
    },
    {
      id: "web",
      color: "bg-[var(--line-web)]",
      title: "Websites and SaaS",
      body: "Web platforms, realtime systems and dashboards for founders, from the first Figma frame to production.",
      href: "#work",
      cta: "See client work",
      img: null,
    },
    {
      id: "content",
      color: "bg-[var(--line-content)]",
      title: "AI content",
      body: "Brightwater, a Pixar-style world of short reversal stories, made with our own reel pipeline.",
      href: "#content",
      cta: "Meet the cast",
      img: "/studio/bw-chloe.jpg",
    },
    {
      id: "trading",
      color: "bg-[var(--line-trading)]",
      title: "Trading research",
      body: "We backtest systematic strategies on index options before a single rupee goes in. Research first, always.",
      href: null,
      cta: null,
      img: null,
    },
  ];

  return (
    <div className="live min-h-full">
      <Reveal />
      <SiteHeader
        links={[
          { label: "Apps", href: "#apps" },
          { label: "Content", href: "#content" },
          { label: "Work", href: "#work", wide: true },
          { label: "Pricing", href: "#pricing", wide: true },
        ]}
      />

      <main>
        {/* Hero: what TVC does on the left, a live wall of its own screens and characters on the right */}
        <section className={`${frame} grid items-center gap-10 pt-6 pb-16 md:grid-cols-12 md:pt-10`}>
          <div className="md:col-span-7">
            <p className="inline-flex items-center gap-3 rounded-full bg-surface px-4 py-2 text-small">
              <span aria-hidden className="live-dot size-2.5 rounded-full bg-[var(--line-apps)]" />
              {onPlay} apps on Google Play{latest ? `, latest release ${dateFmt.format(new Date(latest))}` : ""}
            </p>
            <h1 className="mt-8 text-[clamp(3rem,8.4vw,7.75rem)] leading-[0.92] font-extrabold tracking-[-0.045em] [font-stretch:92%]">
              We build apps, websites and AI shows, and ship every week.
            </h1>
            <p className="mt-8 max-w-[46ch] text-lead leading-[1.45] text-muted">
              TVC is an independent studio in India, led by {founder.name}. We make products for founders and run our own:{" "}
              {apps.length} apps, a Pixar-style reel world, and the pipelines behind them.
            </p>
            <div className="mt-10 flex flex-wrap gap-3">
              <a href={mail("New project")} className={`${button} rounded-full bg-accent font-semibold text-accent-ink hover:bg-ink`}>
                Start a project
              </a>
              <a href="#apps" className={`${button} rounded-full bg-surface font-semibold hover:bg-surface-2`}>
                See our apps
              </a>
            </div>
          </div>

          <div
            aria-hidden
            className="relative hidden h-[min(78svh,760px)] grid-cols-3 gap-3 overflow-hidden md:col-span-5 md:grid [mask-image:linear-gradient(to_bottom,transparent,black_12%,black_88%,transparent)]"
          >
            {WALL.map((col, ci) => (
              <div key={ci} className="drift-col overflow-hidden">
                <div className="drift flex flex-col gap-3" style={{ ["--drift" as string]: `${[46, 62, 52][ci]}s`, marginTop: `${[0, -120, -60][ci]}px` }}>
                  {[...col, ...col].map((t, i) => (
                    // eslint-disable-next-line @next/next/no-img-element
                    <img
                      key={i}
                      src={t.src}
                      alt=""
                      width={360}
                      height={i % 4 === 1 ? 360 : 640}
                      className={`w-full rounded-2xl bg-surface object-cover object-top shadow-[0_8px_30px_-12px_rgb(21_19_15/0.35)] ${i % 4 === 1 ? "aspect-square" : "aspect-[9/16]"}`}
                    />
                  ))}
                </div>
              </div>
            ))}
          </div>
        </section>

        {/* Four business lines, each in its own colour */}
        <section aria-label="What TVC does" className={`${frame} grid gap-3 sm:grid-cols-2 lg:grid-cols-4`}>
          {lines.map((l) => {
            const inner = (
              <>
                <h2 className="text-[clamp(1.75rem,1.2rem+1.6vw,2.5rem)] leading-[1] font-bold tracking-[-0.03em]">{l.title}</h2>
                <p className="mt-4 max-w-[34ch] text-body leading-[1.45] text-white/90">{l.body}</p>
                {l.img && (
                  // eslint-disable-next-line @next/next/no-img-element
                  <img src={l.img} alt="" width={320} height={240} loading="lazy" className="mt-6 aspect-[4/3] w-full rounded-xl object-cover object-top" />
                )}
                {l.cta && <span className="mt-auto pt-6 font-semibold underline decoration-2 underline-offset-[6px]">{l.cta}</span>}
              </>
            );
            const cls = `${l.color} flex min-h-[22rem] flex-col rounded-3xl p-6 text-white md:p-8`;
            return l.href ? (
              <a key={l.id} href={l.href} className={`${cls} transition-transform duration-200 hover:-translate-y-1 active:scale-[0.99]`}>
                {inner}
              </a>
            ) : (
              <div key={l.id} className={cls}>
                {inner}
              </div>
            );
          })}
        </section>

        {/* Our apps: the live release board */}
        <section id="apps" className="scroll-mt-6 pt-16">
          <ReleaseBoard apps={board} initial={board.some((b) => b.slug === "platewise") ? "platewise" : (board[0]?.slug ?? "")} />
        </section>

        {/* Content: the Brightwater cast */}
        <section id="content" className="mt-28 scroll-mt-6 bg-[var(--line-content)] py-20 text-white md:py-28">
          <div className={frame}>
            <div className="grid gap-8 md:grid-cols-12 md:items-end">
              <h2 className="text-[clamp(2.75rem,7vw,6.5rem)] leading-[0.9] font-extrabold tracking-[-0.045em] md:col-span-7">Brightwater</h2>
              <p className="max-w-[44ch] text-lead leading-[1.45] md:col-span-5">
                A sunny city where the people who judge by money keep getting outplayed by the people they underestimate. Short Pixar-style
                reels, coming to Instagram and YouTube Shorts.
              </p>
            </div>
            <ul className="mt-14 grid grid-cols-2 gap-4 sm:grid-cols-3 lg:grid-cols-6">
              {CAST.map((c) => (
                <li key={c.key}>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src={`/studio/bw-${c.key}.jpg`} alt={`${c.name}, a Brightwater character`} width={256} height={256} loading="lazy" className="aspect-square w-full rounded-2xl bg-white/20 object-cover" />
                  <p className="mt-3 font-bold">{c.name}</p>
                  <p className="text-small text-white/85">{c.line}</p>
                </li>
              ))}
            </ul>
          </div>
        </section>

        {/* Services: four short statements in a grid instead of four full screens */}
        <section id="services" className={`${frame} scroll-mt-6 pt-28`}>
          <h2 className="text-head leading-[1] font-bold tracking-[-0.035em]">For founders</h2>
          <ul className="mt-12 grid gap-3 md:grid-cols-2">
            {serviceFields.map((f, i) => (
              <li key={f.id} className={`rounded-3xl p-8 md:p-10 ${i === 0 ? "bg-ink text-bg" : "bg-surface"}`}>
                <h3 className="text-[clamp(1.75rem,1.2rem+1.8vw,2.75rem)] leading-[1] font-bold tracking-[-0.03em]">{f.phrase}</h3>
                <p className={`mt-5 max-w-[48ch] ${i === 0 ? "text-bg/80" : "text-muted"}`}>{f.detail}</p>
              </li>
            ))}
          </ul>
        </section>

        {/* Client work */}
        <section id="work" className={`${frame} scroll-mt-6 pt-28`}>
          <h2 className="text-head leading-[1] font-bold tracking-[-0.035em]">Client work</h2>
          <dl className="mt-12 grid grid-cols-2 gap-3 md:grid-cols-4">
            {proof.map((p) => (
              <div key={p.label} className="flex flex-col-reverse rounded-3xl bg-surface p-6">
                <dt className="mt-3 text-small text-muted">{p.label}</dt>
                <dd className="text-[clamp(2.25rem,1.5rem+2.5vw,3.5rem)] leading-none font-extrabold tracking-[-0.04em] tabular-nums">{p.value}</dd>
              </div>
            ))}
          </dl>
          <ul className="mt-16 grid gap-x-16 gap-y-12 md:grid-cols-2">
            {work.map((w) => (
              <li key={w.id}>
                <h3 className="text-lead leading-[1.3] font-bold">{w.title}</h3>
                <p className="mt-1 text-small text-muted">
                  {w.sector}, {w.years}. {w.stack.join(", ")}
                </p>
                <p className="mt-4 max-w-[52ch]">{w.outcome}</p>
              </li>
            ))}
          </ul>
          <p className="mt-12 text-muted">Names withheld under NDA; references on request.</p>
        </section>

        {/* Process: the weekly loop as one bar, each stage as long as it really takes */}
        <section id="process" className={`${frame} pt-28`}>
          <h2 className="text-head leading-[1] font-bold tracking-[-0.035em]">Shipped in weekly loops</h2>
          <ol className="mt-12 flex flex-col gap-3 md:flex-row">
            {processStages.map((s, i) => {
              const field = ["bg-[var(--line-web)]", "bg-[var(--line-apps)]", "bg-[var(--line-content)]", "bg-[var(--line-trading)]"][i];
              return (
                <li key={s.title} className="flex min-w-0 flex-col" style={{ flexGrow: s.weight, flexBasis: 0 }}>
                  <div className={`${field} rounded-3xl p-6 text-white md:min-h-[11rem]`}>
                    <p className="text-lead leading-[1.15] font-bold">{s.duration}</p>
                    <p className="mt-2 text-white/90">{s.detail}</p>
                  </div>
                </li>
              );
            })}
          </ol>
        </section>

        {/* Pricing */}
        <section id="pricing" className={`${frame} scroll-mt-6 pt-28`}>
          <div className="grid gap-12 md:grid-cols-12">
            <div className="md:col-span-4">
              <h2 className="text-head leading-[1] font-bold tracking-[-0.035em]">Ways to work</h2>
              <p className="mt-6 max-w-[30ch] text-muted">
                Starting prices, so you can tell quickly whether we fit. One senior engineer leads every engagement.
              </p>
              <a href={mail("Which engagement fits?")} className="mt-6 inline-block font-semibold text-accent-text underline decoration-2 underline-offset-[6px] hover:text-ink">
                Ask which one fits
              </a>
            </div>
            <div className="grid gap-3 md:col-span-8 lg:grid-cols-2">
              {groups.map((g) => (
                <div key={g.name} className="rounded-3xl bg-surface p-8">
                  <h3 className="text-lead font-bold">{g.name}</h3>
                  <ul className="mt-6 space-y-6">
                    {g.items.map((e) => (
                      <li key={e.id}>
                        <div className="flex items-baseline justify-between gap-6 text-lead">
                          <span className="font-semibold">{e.name}</span>
                          <span className="tabular-nums whitespace-nowrap">{price(e.starts)}</span>
                        </div>
                        <p className="mt-1 max-w-[40ch] text-muted">
                          {e.cadence}. {e.bestFor} {e.includes.join(", ")}.
                        </p>
                      </li>
                    ))}
                  </ul>
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* The close */}
        <section id="contact" className={`${frame} pt-28`}>
          <div className="rounded-[2rem] bg-ink px-6 py-16 text-bg md:px-14 md:py-24">
            <h2 className="text-[clamp(3rem,9vw,8.5rem)] leading-[0.9] font-extrabold tracking-[-0.045em]">Ship yours with us.</h2>
            <div className="mt-12 grid gap-6 md:grid-cols-12 md:items-end">
              <p className="text-lead leading-[1.45] text-bg/85 md:col-span-6">
                Tell us what you&rsquo;re building and when it needs to be live. We reply within a working day.
              </p>
              <a href={mail("New project")} className={`${button} min-h-14 rounded-full bg-accent font-semibold text-accent-ink hover:bg-bg hover:text-ink md:col-span-3 md:col-start-10`}>
                Start a project
              </a>
            </div>
          </div>
        </section>
      </main>

      <footer className={`${frame} mt-16 flex flex-wrap items-center justify-between gap-6 py-10 text-small text-muted`}>
        <span>
          © {new Date().getFullYear()} {developer.displayName}, {founder.location}
        </span>
        <ul className="flex flex-wrap gap-6">
          <li>
            <a href={`mailto:${developer.supportEmail}`} className="hover:text-ink">
              {developer.supportEmail}
            </a>
          </li>
          {social.instagram && (
            <li>
              <a href={social.instagram} target="_blank" rel="noopener noreferrer" className="hover:text-ink">
                Instagram
              </a>
            </li>
          )}
          <li>
            <Link href="/privacy" className="hover:text-ink">
              Privacy
            </Link>
          </li>
        </ul>
      </footer>
    </div>
  );
}
