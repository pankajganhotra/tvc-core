"use client";

import { useState } from "react";

export type BoardApp = {
  slug: string;
  name: string;
  tagline: string;
  stage: string;
  hasIcon: boolean;
  release?: { track: string; trackId: string; versionCode: string; date: string; notes: string };
  links: { label: string; href: string; external?: boolean }[];
  media?: { kind: "image" | "video"; src: string; poster?: string; alt: string };
};

/**
 * The release board: pick one of our apps and see where it really stands on Google Play — the track,
 * the build number, when it shipped, what changed — and the exact command that shipped it.
 * Data comes from the registry at build time. Without script the first app shows.
 */
export function ReleaseBoard({ apps, initial }: { apps: BoardApp[]; initial: string }) {
  const [slug, setSlug] = useState(initial);
  const app = apps.find((a) => a.slug === slug) ?? apps[0];

  return (
    <div className="mx-auto mt-[var(--section-gap)] max-w-[1440px] px-[var(--margin)]">
      <h3 className="rise font-display text-head leading-[1] font-semibold tracking-[-0.035em]" data-step={0}>
        Where each one stands today
      </h3>

      <div role="radiogroup" aria-label="Choose an app" className="rise mt-10 flex flex-wrap gap-3" data-step={1}>
        {apps.map((a) => {
          const on = a.slug === app.slug;
          return (
            <button
              key={a.slug}
              type="button"
              role="radio"
              aria-checked={on}
              onClick={() => setSlug(a.slug)}
              className={`flex min-h-12 items-center gap-3 py-2 pr-5 pl-2 text-body transition-[background-color,color,transform] duration-150 active:scale-[0.97] ${
                on ? "bg-ink text-bg" : "bg-surface text-ink hover:bg-surface-2"
              }`}
            >
              {a.hasIcon ? (
                // eslint-disable-next-line @next/next/no-img-element
                <img src={`/app-icons/${a.slug}.png`} alt="" width={36} height={36} className="size-9 rounded-[8px]" />
              ) : (
                <span aria-hidden className="flex size-9 items-center justify-center rounded-[8px] bg-surface-2 text-small text-ink">
                  {a.name.slice(0, 2)}
                </span>
              )}
              {a.name}
            </button>
          );
        })}
      </div>

      <div className="rise mt-12 grid grid-cols-1 gap-10 md:grid-cols-12" data-step={2} aria-live="polite">
        <div className="min-w-0 md:col-span-7">
          <p className="font-display text-head leading-[1.05] font-semibold tracking-[-0.03em]">
            {app.name} is in {app.stage.toLowerCase()}.
          </p>
          <p className="mt-4 max-w-[52ch]">{app.tagline}</p>

          {app.release ? (
            <>
              <dl className="mt-10 grid grid-cols-2 gap-x-8 gap-y-6 sm:grid-cols-3">
                <div>
                  <dt className="text-small text-muted">Track</dt>
                  <dd className="mt-1 text-lead">{app.release.track}</dd>
                </div>
                <div>
                  <dt className="text-small text-muted">Build</dt>
                  <dd className="mt-1 text-lead tabular-nums">{app.release.versionCode}</dd>
                </div>
                <div>
                  <dt className="text-small text-muted">Shipped</dt>
                  <dd className="mt-1 text-lead">{app.release.date}</dd>
                </div>
              </dl>
              <p className="mt-8 max-w-[52ch]">
                <span className="text-muted">What changed: </span>
                {app.release.notes}
              </p>
              <pre className="mt-8 overflow-x-auto bg-surface p-5 text-small leading-7">
                <code>
                  <span className="text-muted">$ </span>./tvc release {app.slug} --aab app-release.aab --track {app.release.trackId} --commit
                </code>
              </pre>
            </>
          ) : (
            <p className="mt-10 max-w-[52ch] text-muted">Not on Google Play yet. It ships through the same pipeline once its first build is ready.</p>
          )}

          {app.links.length > 0 && (
            <div className="mt-8 flex flex-wrap gap-x-6 gap-y-3">
              {app.links.map((l) => (
                <a
                  key={l.label}
                  href={l.href}
                  {...(l.external ? { target: "_blank", rel: "noopener noreferrer" } : {})}
                  className="text-accent-text underline decoration-1 underline-offset-[6px] transition-colors duration-150 hover:text-ink"
                >
                  {l.label}
                </a>
              ))}
            </div>
          )}
        </div>

        <div className="min-w-0 md:col-span-4 md:col-start-9">
          {app.media?.kind === "video" ? (
            <video
              key={app.slug}
              src={app.media.src}
              poster={app.media.poster}
              autoPlay
              muted
              loop
              playsInline
              aria-label={app.media.alt}
              className="aspect-[9/16] w-full bg-surface object-cover"
            />
          ) : app.media ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img key={app.slug} src={app.media.src} alt={app.media.alt} width={720} height={1440} loading="lazy" className="aspect-[9/16] w-full bg-surface object-cover" />
          ) : app.hasIcon ? (
            // eslint-disable-next-line @next/next/no-img-element
            <img key={app.slug} src={`/app-icons/${app.slug}.png`} alt={`${app.name} app icon`} width={512} height={512} className="aspect-square w-full bg-surface object-cover" />
          ) : (
            <div className="flex aspect-square w-full items-center justify-center bg-surface font-display text-display font-light text-muted">
              {app.name.slice(0, 2)}
            </div>
          )}
        </div>
      </div>
    </div>
  );
}
