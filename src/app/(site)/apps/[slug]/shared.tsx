import Link from "next/link";
import { notFound } from "next/navigation";
import { textLink } from "@/components/site-chrome";
import { appUrls, getApp, getApps, getShared, hasIcon, isTesting, testPagePath } from "@/lib/registry";
import type { App } from "@/lib/schema";

export const appStaticParams = () => getApps().map((a) => ({ slug: a.slug }));

export async function loadApp(params: Promise<{ slug: string }>): Promise<App> {
  const app = getApp((await params).slug);
  if (!app) notFound();
  return app;
}

/**
 * Long-form pages for one app (privacy, terms, support, deletion, testing): the reading column on the
 * left, and on the right the app itself (its icon at size) with its other pages, so the reader always
 * knows whose document this is and where the rest lives.
 */
export function PolicyShell({
  app,
  title,
  children,
}: {
  app: App;
  title: string;
  children: React.ReactNode;
}) {
  const { developer, policy } = getShared();
  const urls = appUrls(app);
  const pages = [
    { label: `About ${app.name}`, href: urls.page },
    ...(isTesting(app) ? [{ label: "Join the test", href: testPagePath(app) }] : []),
    { label: "Privacy policy", href: urls.privacy },
    { label: "Terms of use", href: urls.terms },
    ...(app.privacy.accounts ? [{ label: "Delete your account", href: urls.deleteAccount }] : []),
    { label: "Support", href: urls.support },
  ];

  return (
    <article className="grid gap-14 md:grid-cols-12">
      <div className="md:col-span-7">
        <h1 className="rise font-display text-head leading-[1.02] font-light tracking-[-0.04em]" data-step={0}>
          {title}
        </h1>
        <p className="rise mt-4 text-small text-muted" data-step={1}>
          {app.name} by {developer.displayName}. Effective {policy.effectiveDate}.
        </p>
        <div className="policy rise mt-10 max-w-[68ch]" data-step={2}>
          {children}
        </div>
      </div>
      <aside className="rise md:col-span-4 md:col-start-9" data-step={1}>
        <div className="md:sticky md:top-8">
          <Link href={urls.page} className="group block">
            {hasIcon(app.slug) ? (
              // eslint-disable-next-line @next/next/no-img-element
              <img
                src={`/app-icons/${app.slug}.png`}
                alt={`${app.name} app icon`}
                width={512}
                height={512}
                className="aspect-square w-full max-w-[22rem] bg-surface object-cover transition-transform duration-300 group-hover:scale-[1.02]"
              />
            ) : (
              <div aria-hidden className="flex aspect-square w-full max-w-[22rem] items-center justify-center bg-surface font-display text-display font-light text-muted">
                {app.name.slice(0, 2)}
              </div>
            )}
            <p className="mt-6 text-lead">{app.name}</p>
          </Link>
          <p className="mt-1 max-w-[32ch] text-muted">{app.tagline}</p>
          <nav aria-label={`${app.name} pages`} className="mt-8">
            <ul className="flex flex-col gap-3">
              {pages.map((p) => (
                <li key={p.href}>
                  <Link href={p.href} className={textLink}>
                    {p.label}
                  </Link>
                </li>
              ))}
            </ul>
          </nav>
        </div>
      </aside>
    </article>
  );
}
