import type { Metadata } from "next";
import Link from "next/link";
import { STATUS_LABEL } from "@/components/app-icon";
import { button, textLink } from "@/components/site-chrome";
import { appMedia, appScreens } from "@/content/media";
import { appUrls, getApp, getReleases, hasIcon, isTesting, playStoreUrl, supportEmail, testPagePath } from "@/lib/registry";
import { appStaticParams, loadApp } from "./shared";

export const dynamicParams = false;
export const generateStaticParams = appStaticParams;

export async function generateMetadata({ params }: PageProps<"/apps/[slug]">): Promise<Metadata> {
  const app = getApp((await params).slug);
  // The same page answers on <slug>.thevibecoder.co.in; search engines get the one address.
  return { title: app?.name, description: app?.tagline, alternates: app && { canonical: appUrls(app).page } };
}

const TRACK: Record<string, string> = { internal: "Internal testing", alpha: "Closed testing", beta: "Open testing", production: "Production" };
const dateFmt = new Intl.DateTimeFormat("en-GB", { day: "numeric", month: "long", year: "numeric", timeZone: "UTC" });

export default async function AppPage({ params }: PageProps<"/apps/[slug]">) {
  const app = await loadApp(params);
  const urls = appUrls(app);
  const testing = isTesting(app);
  const last = getReleases(app.slug).at(-1);
  const media = appMedia[app.slug];
  const screens = appScreens[app.slug] ?? [];
  const ext = { target: "_blank", rel: "noopener noreferrer" } as const;

  const primary =
    app.status === "production"
      ? { label: "Get it on Google Play", href: playStoreUrl(app), external: true }
      : testing
        ? { label: "Join the test", href: testPagePath(app), external: false }
        : null;

  return (
    <>
      {/* The app: its name and status beside its own picture */}
      <section className="grid gap-10 md:grid-cols-12 md:items-end">
        <div className="md:col-span-7">
          <h1 className="rise font-display text-display leading-[0.92] font-light tracking-[-0.05em]">{app.name}</h1>
          {app.tagline && <p className="rise mt-8 max-w-[34ch] text-lead leading-[1.45]">{app.tagline}</p>}
          <p className="mt-4 text-muted">
            {STATUS_LABEL[app.status]}
            {last ? `, build ${last.versionCode} shipped ${dateFmt.format(new Date(last.at))}.` : "."}
          </p>
          <div className="rise mt-10 flex flex-wrap items-center gap-x-8 gap-y-4" data-step={2}>
            {primary &&
              (primary.external ? (
                <a href={primary.href} {...ext} className={`${button} bg-accent text-accent-ink hover:bg-ink hover:text-bg`}>
                  {primary.label}
                </a>
              ) : (
                <Link href={primary.href} className={`${button} bg-accent text-accent-ink hover:bg-ink hover:text-bg`}>
                  {primary.label}
                </Link>
              ))}
            {testing && (
              <a href={playStoreUrl(app)} {...ext} className={textLink}>
                Open in Google Play
              </a>
            )}
            {app.quickInstallUrl && (
              <a href={app.quickInstallUrl} {...ext} className={textLink}>
                Quick install
              </a>
            )}
            {app.web.url && (
              <a href={app.web.url} {...ext} className={textLink}>
                Open the web app
              </a>
            )}
          </div>
          {app.quickInstallUrl && (
            <p className="mt-4 max-w-[52ch] text-small text-muted">
              Quick install needs Internal app sharing turned on in the Play Store once.{" "}
              <Link href={`${testPagePath(app)}#quick-install`} className={textLink}>
                How to turn it on
              </Link>
            </p>
          )}
        </div>
        {/* Without footage or a screenshot the icon is the picture, so it takes a wider column */}
        <div className={`rise ${media ? "md:col-span-4 md:col-start-9" : "md:col-span-5 md:col-start-8"}`} data-step={1}>
          {media?.kind === "video" ? (
            <video src={media.src} poster={media.poster} autoPlay muted loop playsInline aria-label={media.alt} className="aspect-[9/16] w-full bg-surface object-cover" />
          ) : media ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img src={media.src} alt={media.alt} width={720} height={1440} className="aspect-[9/16] w-full bg-surface object-cover" />
          ) : hasIcon(app.slug) ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img src={`/app-icons/${app.slug}.png`} alt={`${app.name} app icon`} width={512} height={512} className="aspect-square w-full bg-surface object-cover" />
          ) : (
            <div aria-hidden className="flex aspect-square w-full items-center justify-center bg-surface font-display text-display font-light text-muted">
              {app.name.slice(0, 2)}
            </div>
          )}
        </div>
      </section>

      {/* What it is, in the store listing's own words */}
      {app.description && (
        <section className="mt-[var(--section-gap)] grid gap-10 md:grid-cols-12">
          <h2 className="rise font-display text-head leading-[1] font-light tracking-[-0.04em] md:col-span-4">About {app.name}</h2>
          <p className="rise max-w-[62ch] whitespace-pre-line md:col-span-7 md:col-start-6" data-step={1}>{app.description}</p>
        </section>
      )}

      {screens.length > 0 && (
        <section className="mt-[var(--section-gap)]">
          <h2 className="rise font-display text-head leading-[1] font-light tracking-[-0.04em]">On the phone</h2>
          <ul className="mt-12 grid grid-cols-2 gap-1.5 md:grid-cols-4">
            {screens.map((sc) => (
              <li key={sc.src} className="rise" data-step={1}>
                <figure>
                  {/* eslint-disable-next-line @next/next/no-img-element */}
                  <img src={sc.src} alt={sc.alt} width={720} height={1480} loading="lazy" className="aspect-[9/16] w-full bg-surface object-cover object-top" />
                  <figcaption className="mt-3 text-small text-muted">{sc.caption}</figcaption>
                </figure>
              </li>
            ))}
          </ul>
        </section>
      )}

      {/* The latest release, straight from the registry */}
      {last && (
        <section className="mt-[var(--section-gap)] bg-surface p-[var(--margin)] md:p-12">
          <h2 className="rise font-display text-head leading-[1] font-light tracking-[-0.04em]">Latest release</h2>
          <dl className="rise mt-10 grid grid-cols-2 gap-x-8 gap-y-6 md:grid-cols-4">
            <div>
              <dt className="text-small text-muted">Track</dt>
              <dd className="mt-1 text-lead">{TRACK[last.track] ?? last.track}</dd>
            </div>
            <div>
              <dt className="text-small text-muted">Build</dt>
              <dd className="mt-1 text-lead tabular-nums">{last.versionCode}</dd>
            </div>
            <div>
              <dt className="text-small text-muted">Shipped</dt>
              <dd className="mt-1 text-lead">{dateFmt.format(new Date(last.at))}</dd>
            </div>
            {last.notes && (
              <div className="col-span-2 md:col-span-1">
                <dt className="text-small text-muted">What changed</dt>
                <dd className="mt-1">{last.notes}</dd>
              </div>
            )}
          </dl>
        </section>
      )}

      <section className="mt-[var(--section-gap)] grid gap-10 md:grid-cols-12">
        <h2 className="rise font-display text-head leading-[1] font-light tracking-[-0.04em] md:col-span-4">Legal and support</h2>
        <ul className="rise flex flex-col gap-4 text-lead md:col-span-7 md:col-start-6" data-step={1}>
          <li><Link className={textLink} href={urls.privacy}>Privacy policy</Link></li>
          <li><Link className={textLink} href={urls.terms}>Terms of use</Link></li>
          {app.privacy.accounts && (
            <li><Link className={textLink} href={urls.deleteAccount}>Delete your account</Link></li>
          )}
          <li><Link className={textLink} href={urls.support}>Get support</Link></li>
          <li><a className={textLink} href={`mailto:${supportEmail()}`}>{supportEmail()}</a></li>
        </ul>
      </section>
    </>
  );
}
