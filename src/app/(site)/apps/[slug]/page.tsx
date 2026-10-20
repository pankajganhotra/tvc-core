import type { Metadata } from "next";
import Link from "next/link";
import { AppIcon, STATUS_LABEL } from "@/components/app-icon";
import { appUrls, getApp, isTesting, playStoreUrl, supportEmail, testPagePath } from "@/lib/registry";
import { appStaticParams, loadApp } from "./shared";

export const dynamicParams = false;
export const generateStaticParams = appStaticParams;

export async function generateMetadata({ params }: PageProps<"/apps/[slug]">): Promise<Metadata> {
  const app = getApp((await params).slug);
  return { title: app?.name, description: app?.tagline };
}

export default async function AppPage({ params }: PageProps<"/apps/[slug]">) {
  const app = await loadApp(params);
  const urls = appUrls(app);
  const testing = isTesting(app);

  return (
    <>
      <div className="flex items-start gap-5">
        <AppIcon app={app} size={88} />
        <div>
          <h1 className="text-3xl font-semibold tracking-tight">{app.name}</h1>
          <p className="mt-1 text-muted">{app.tagline}</p>
          <p className="mt-2 text-xs uppercase tracking-wider text-muted">{STATUS_LABEL[app.status]}</p>
        </div>
      </div>

      {app.description && (
        <p className="mt-8 max-w-2xl whitespace-pre-line leading-7">{app.description}</p>
      )}

      <div className="mt-8 flex flex-wrap gap-3">
        {app.status === "production" && (
          <a href={playStoreUrl(app)} target="_blank" rel="noopener noreferrer" className="rounded-lg bg-accent px-4 py-2 text-sm font-medium text-white">
            Get it on Google Play
          </a>
        )}
        {testing && (
          <>
            <Link href={testPagePath(app)} className="rounded-lg bg-accent px-4 py-2 text-sm font-medium text-white">
              Join the test
            </Link>
            <a href={playStoreUrl(app)} target="_blank" rel="noopener noreferrer" className="rounded-lg border border-line px-4 py-2 text-sm">
              Open in Google Play
            </a>
          </>
        )}
        {app.quickInstallUrl && (
          <a href={app.quickInstallUrl} target="_blank" rel="noopener noreferrer" className="rounded-lg border border-accent px-4 py-2 text-sm font-medium text-accent">
            Quick install
          </a>
        )}
        {app.web.url && (
          <a href={app.web.url} target="_blank" rel="noopener noreferrer" className="rounded-lg border border-line px-4 py-2 text-sm">
            Open web app
          </a>
        )}
      </div>
      {app.quickInstallUrl && (
        <p className="mt-3 text-sm text-muted">
          Quick install needs Internal app sharing turned on in the Play Store once —{" "}
          <Link href={`${testPagePath(app)}#quick-install`} className="text-accent hover:underline">how to</Link>.
        </p>
      )}

      <section className="mt-12 border-t border-line pt-6">
        <h2 className="mb-3 text-sm font-medium uppercase tracking-wider text-muted">Legal & support</h2>
        <ul className="flex flex-wrap gap-x-6 gap-y-2 text-sm">
          <li><Link className="hover:text-accent" href={urls.privacy}>Privacy policy</Link></li>
          <li><Link className="hover:text-accent" href={urls.terms}>Terms of use</Link></li>
          {app.privacy.accounts && (
            <li><Link className="hover:text-accent" href={urls.deleteAccount}>Delete account</Link></li>
          )}
          <li><Link className="hover:text-accent" href={urls.support}>Support</Link></li>
          <li><a className="hover:text-accent" href={`mailto:${supportEmail()}`}>{supportEmail()}</a></li>
        </ul>
      </section>
    </>
  );
}
