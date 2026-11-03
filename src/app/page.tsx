import Link from "next/link";
import { IconGlyph } from "@/components/home/icon-glyph";
import { ReleaseBoard, type BoardApp } from "@/components/home/release-board";
import { Reveal } from "@/components/home/reveal";
import { Showcase } from "@/components/home/showcase";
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

const frame = "mx-auto w-full max-w-[1440px] px-[var(--margin)]";
const button =
  "inline-flex min-h-12 items-center justify-center px-6 text-body transition-[background-color,color,transform] duration-150 active:scale-[0.97]";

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

/** Pictures and footage of our own apps, where we have them. */
const MEDIA: Record<string, BoardApp["media"]> = {
  "kafila-run": {
    kind: "video",
    src: "/studio/kr-reel.mp4",
    poster: "/studio/kr-reel.jpg",
    alt: "Kafila Run gameplay: the march swipes between lanes and hops a barricade",
  },
  brickblocker: { kind: "image", src: "/studio/bb-play.jpg", alt: "Brick Blocker gameplay: glossy bricks, the ball and the paddle" },
};

/** Real screens from our apps, shown as a band under the release board. */
const SCREENS = [
  { src: "/studio/kr-hop.jpg", alt: "Kafila Run: the leader hops a striped barricade while the march follows", caption: "Kafila Run, hopping a barricade" },
  { src: "/studio/kr-barricades.jpg", alt: "Kafila Run: the march walks up a three-lane street towards barricades", caption: "Kafila Run, three lanes" },
  { src: "/studio/kr-officer.jpg", alt: "Kafila Run: an officer with a shield blocks the march's lane", caption: "Kafila Run, an officer ahead" },
  { src: "/studio/bb-menu.jpg", alt: "Brick Blocker start screen with the play button over the brick wall", caption: "Brick Blocker, start screen" },
];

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
      media: MEDIA[app.slug],
    };
  });
}

export default function Home() {
  const { developer, social } = getShared();
  const mail = (subject: string) => `mailto:${developer.supportEmail}?subject=${encodeURIComponent(subject)}`;
  const apps = [...getPublicApps()].sort((a, b) => ORDER.indexOf(a.status) - ORDER.indexOf(b.status));
  const icons = apps.filter((a) => hasIcon(a.slug)).map((a) => ({ slug: a.slug, name: a.name }));
  const board = boardApps(apps);
  const bb = board.find((a) => a.slug === "brickblocker");
  const groups = [
    { name: "One-off, in US dollars", items: engagements.filter((e) => e.id === "sprint") },
    { name: "Monthly, in US dollars", items: engagements.filter((e) => e.id !== "sprint") },
  ];
  const price = (starts: string) => starts.replace(/^from \$/, "from ").replace(/k\b/, ",000").replace("4.5,000", "4,500");

  return (
    <>
      <Reveal />
      <header className={`${frame} flex items-center justify-between py-6`}>
        <Link href="/" className="font-display text-lead leading-none font-medium tracking-[-0.03em]" aria-label="TVC, TheVibeCoder, home">
          tvc<span className="text-accent-text">.</span>
        </Link>
        <nav aria-label="Main" className="flex items-center gap-6 text-small sm:gap-10">
          <a href="#apps" className="hidden transition-colors hover:text-accent-text sm:inline">Apps</a>
          <a href="#services" className="hidden transition-colors hover:text-accent-text sm:inline">Services</a>
          <a href="#work" className="hidden transition-colors hover:text-accent-text md:inline">Work</a>
          <a href="#pricing" className="hidden transition-colors hover:text-accent-text md:inline">Pricing</a>
          <a href={mail("New project")} className={`${button} bg-ink px-5 text-small text-bg hover:bg-accent hover:text-accent-ink`}>
            Start a project
          </a>
        </nav>
      </header>

      <main>
        {/* Hero: the studio's name, its own app icons set in as the "o" */}
        <section className={`${frame} flex min-h-[calc(100svh-6rem)] flex-col justify-between pb-10`}>
          <h1
            aria-label="The Vibe Coder"
            className="my-auto text-center font-display text-[19vw] leading-[0.9] font-light tracking-[-0.05em] md:text-display md:whitespace-nowrap"
          >
            <span className="block md:inline">The Vibe </span>
            <span className="block md:inline">
              C<IconGlyph icons={icons} />
              der
            </span>
          </h1>
          <div className="grid gap-6 md:grid-cols-12 md:items-end">
            <p className="text-lead leading-[1.45] md:col-span-6 md:col-start-5">
              An independent studio in India, led by {founder.name}. We build web platforms, realtime systems and mobile
              apps for founders, and ship {apps.length} apps of our own to Google Play.
            </p>
            <div className="flex flex-wrap items-center gap-6 md:col-span-2 md:col-start-11 md:justify-end">
              <a href={mail("New project")} className={`${button} w-full bg-accent text-accent-ink hover:bg-ink hover:text-bg md:w-auto`}>
                Start a project
              </a>
            </div>
          </div>
        </section>

        {/* Our apps: one real screenshot at three distances, then the live release board */}
        <section id="apps" className="scroll-mt-6 pt-[var(--section-gap)]">
          <Showcase
            first="Our own apps,"
            second="same pipeline."
            image="/studio/bb-play.jpg"
            alt="Brick Blocker gameplay: rows of glossy bricks, the ball in flight and the paddle"
            caption={
              bb?.release
                ? `Brick Blocker, a one-thumb brick breaker. Build ${bb.release.versionCode} reached ${bb.release.track.toLowerCase()} on ${bb.release.date}.`
                : "Brick Blocker, a one-thumb brick breaker."
            }
          />
          <ReleaseBoard apps={board} initial="kafila-run" />
          <ul className={`${frame} mt-[var(--section-gap)] grid grid-cols-2 gap-1.5 md:grid-cols-4`}>
            {SCREENS.map((sc, i) => (
              <li key={sc.src} className="rise" data-step={i}>
                <figure>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src={sc.src} alt={sc.alt} width={720} height={1480} loading="lazy" className="aspect-[9/16] w-full bg-surface object-cover object-top" />
                  <figcaption className="mt-3 text-small text-muted">{sc.caption}</figcaption>
                </figure>
              </li>
            ))}
          </ul>
        </section>

        {/* Services: one statement per colour field */}
        <section id="services" className="mt-[var(--section-gap)] scroll-mt-6">
          {serviceFields.map((f, i) => {
            const mirror = i % 2 === 1;
            const field = ["bg-paper text-paper-ink", "bg-red text-red-ink", "bg-surface-2 text-ink", "bg-paper text-paper-ink"][i];
            const Heading = i === 0 ? "h2" : "h3";
            return (
              <div key={f.id} className={`${field} min-h-[64svh] md:min-h-[70svh]`}>
                <div className={`${frame} grid min-h-[inherit] grid-rows-[auto_1fr_auto] py-[var(--margin)] md:grid-cols-12`}>
                  <p
                    className={`rise row-start-1 max-w-[30ch] pt-4 md:col-span-4 ${mirror ? "md:col-start-2" : "md:col-start-8"} ${
                      mirror ? "text-right md:text-left" : ""
                    }`}
                    data-step={0}
                  >
                    {f.detail}
                  </p>
                  <Heading
                    className={`rise row-start-3 font-display text-[13vw] leading-[0.92] font-light tracking-[-0.05em] md:col-span-12 md:text-display ${
                      mirror ? "md:text-right" : ""
                    }`}
                    data-step={1}
                  >
                    {f.phrase}
                  </Heading>
                </div>
              </div>
            );
          })}
        </section>

        {/* Client work: the names as one paragraph, then what each was */}
        <section id="work" className={`${frame} scroll-mt-6 pt-[var(--section-gap)]`}>
          <div className="rise max-w-[58rem] text-lead leading-[1.45]" data-step={0}>
            <h2 className="inline font-medium">Client work: </h2>
            <p className="inline text-muted">
              {work.map((w, i) => (
                <span key={w.id}>
                  {i === work.length - 1 ? "and " : ""}
                  <span className="text-ink">{w.title.charAt(0).toLowerCase() + w.title.slice(1)}</span>
                  {i < work.length - 1 ? ", " : "."}
                </span>
              ))}{" "}
              Names withheld under NDA; references on request.
            </p>
          </div>

          <dl className="rise mt-20 grid grid-cols-2 gap-x-8 gap-y-10 md:grid-cols-4" data-step={1}>
            {proof.map((p) => (
              <div key={p.label}>
                <dd className="font-display text-head leading-none font-light tracking-[-0.04em] tabular-nums">{p.value}</dd>
                <dt className="mt-3 text-small text-muted">{p.label}</dt>
              </div>
            ))}
          </dl>

          <ul className="mt-20 grid gap-x-16 gap-y-14 md:grid-cols-2">
            {work.map((w, i) => (
              <li key={w.id} className="rise" data-step={i % 2}>
                <h3 className="text-lead leading-[1.3] font-medium">{w.title}</h3>
                <p className="mt-1 text-small text-muted">
                  {w.sector}, {w.years} · {w.stack.join(", ")}
                </p>
                <p className="mt-4 max-w-[52ch]">{w.outcome}</p>
              </li>
            ))}
          </ul>
        </section>

        {/* Process: the weekly loop as one bar, each stage as long as it really takes */}
        <section id="process" className={`${frame} pt-[var(--section-gap)]`}>
          <h2 className="rise font-display text-head leading-[1] font-light tracking-[-0.04em]" data-step={0}>
            Shipped in weekly loops
          </h2>
          <ol data-ui className="rise mt-16 flex flex-col gap-1.5 md:flex-row" data-step={1}>
            {processStages.map((s, i) => {
              const field = ["bg-paper text-paper-ink", "bg-red text-red-ink", "bg-surface-2 text-ink", "bg-muted text-bg"][i];
              return (
                <li key={s.title} className="flex min-w-0 flex-col" style={{ flexGrow: s.weight, flexBasis: 0 }}>
                  <div className={`${field} min-h-[4.5rem] p-5 md:h-[22vh]`} style={{ minHeight: undefined }}>
                    <p className="text-lead leading-[1.15]">{s.duration}</p>
                    <p className="mt-2 text-body md:hidden">{s.detail}</p>
                  </div>
                  <p className="mt-4 hidden max-w-[22ch] pr-4 md:block">
                    <span className="sr-only">{s.title}. </span>
                    {s.detail}
                  </p>
                </li>
              );
            })}
          </ol>
        </section>

        {/* Pricing, set like a menu */}
        <section id="pricing" className={`${frame} scroll-mt-6 pt-[var(--section-gap)]`}>
          <div className="grid gap-12 md:grid-cols-12">
            <div className="md:col-span-3">
              <h2 className="rise font-display text-head leading-[1] font-light tracking-[-0.04em]" data-step={0}>
                Ways to work
              </h2>
              <p className="rise mt-6 max-w-[28ch]" data-step={1}>
                Starting prices, so you can tell quickly whether we fit. One senior engineer leads every engagement.
              </p>
              <a
                href={mail("Which engagement fits?")}
                className="rise mt-6 inline-block text-accent-text underline decoration-1 underline-offset-[6px] transition-colors hover:text-ink"
                data-step={2}
              >
                Ask which one fits
              </a>
            </div>
            <div className="grid gap-x-16 md:col-span-8 md:col-start-5 lg:grid-cols-2">
              {groups.map((g, gi) => (
                <div key={g.name} className="rise" data-step={gi + 1}>
                  <h3 className="mt-12 text-lead font-medium first:mt-0 lg:mt-0">{g.name}</h3>
                  <ul className="mt-6 space-y-[22px]">
                    {g.items.map((e) => (
                      <li key={e.id}>
                        <div className="flex items-baseline justify-between gap-6 text-lead">
                          <span>{e.name}</span>
                          <span className="tabular-nums whitespace-nowrap">{price(e.starts)}</span>
                        </div>
                        <p className="mt-1 max-w-[36ch] text-muted">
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

        {/* The close: the page's colours flip */}
        <section id="contact" className="mt-[var(--section-gap)] bg-paper text-paper-ink">
          <div className={`${frame} flex min-h-[80svh] flex-col justify-between py-[var(--margin)] md:min-h-[90svh]`}>
            <h2 className="rise pt-[12vh] font-display text-[15vw] leading-[0.9] font-light tracking-[-0.05em] md:text-display" data-step={0}>
              Ship yours
              <br />
              with us.
            </h2>
            <div className="grid gap-6 pb-6 md:grid-cols-12 md:items-end">
              <p className="rise text-lead leading-[1.45] md:col-span-5" data-step={1}>
                Tell us what you&rsquo;re building and when it needs to be live. We reply within a working day.
              </p>
              <a
                href={mail("New project")}
                className={`rise ${button} min-h-14 w-full bg-accent text-accent-ink hover:bg-paper-ink hover:text-paper md:col-span-3 md:col-start-10`}
                data-step={2}
              >
                Start a project
              </a>
            </div>
          </div>
        </section>
      </main>

      <footer className="relative overflow-hidden bg-red text-red-ink">
        <div className={`${frame} grid gap-10 pt-24 pb-[calc(clamp(6rem,24vw,22rem)*0.75)] md:grid-cols-12`}>
          <div className="md:col-span-7">
            <h2 className="font-display text-head leading-[1] font-light tracking-[-0.04em]">
              Or just say hello.
            </h2>
            <a
              href={`mailto:${developer.supportEmail}`}
              className={`${button} mt-8 w-full bg-red-ink text-red hover:bg-paper-ink hover:text-paper md:w-auto`}
            >
              {developer.supportEmail}
            </a>
          </div>
          <ul className="flex flex-wrap gap-x-6 gap-y-3 md:col-span-3 md:col-start-10 md:flex-col">
            {social.instagram && (
              <li>
                <a href={social.instagram} target="_blank" rel="noopener noreferrer" className="underline decoration-1 underline-offset-[6px] hover:no-underline">
                  Instagram
                </a>
              </li>
            )}
            <li>
              <a href="#apps" className="underline decoration-1 underline-offset-[6px] hover:no-underline">Our apps</a>
            </li>
            <li>
              <Link href="/privacy" className="underline decoration-1 underline-offset-[6px] hover:no-underline">Privacy</Link>
            </li>
          </ul>
        </div>
        <div className={`${frame} relative z-10 flex flex-wrap justify-between gap-2 text-small`}>
          <span>© {new Date().getFullYear()} {developer.displayName}</span>
          <span>{founder.location}</span>
        </div>
        <p
          aria-hidden
          className="pointer-events-none -mb-[0.32em] pl-[var(--margin)] font-display text-[clamp(6rem,26vw,30rem)] leading-[0.8] font-medium tracking-[-0.06em] whitespace-nowrap select-none"
        >
          thevibecoder
        </p>
      </footer>
    </>
  );
}
