import Link from "next/link";
import { notFound } from "next/navigation";
import { AppIcon } from "@/components/app-icon";
import { getApp, getApps, getShared } from "@/lib/registry";
import type { App } from "@/lib/schema";

export const appStaticParams = () => getApps().map((a) => ({ slug: a.slug }));

export async function loadApp(params: Promise<{ slug: string }>): Promise<App> {
  const app = getApp((await params).slug);
  if (!app) notFound();
  return app;
}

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
  return (
    <article>
      <Link href={`/apps/${app.slug}`} className="flex items-center gap-3 text-sm text-muted hover:text-foreground">
        <AppIcon app={app} size={32} />
        {app.name}
      </Link>
      <h1 className="mt-6 text-3xl font-semibold tracking-tight">{title}</h1>
      <p className="mt-2 text-sm text-muted">
        {app.name} by {developer.displayName} · Effective {policy.effectiveDate}
      </p>
      <div className="policy mt-6 max-w-2xl">{children}</div>
    </article>
  );
}
