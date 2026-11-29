import fs from "node:fs";
import path from "node:path";
import {
  appSchema,
  kpiSchema,
  releaseSchema,
  sharedSchema,
  type App,
  type Kpis,
  type Release,
  type Shared,
} from "./schema";

// Registry root: this repo today; a checkout of tvc-core (REGISTRY_DIR) once the site is its own repo.
const ROOT = process.env.REGISTRY_DIR ? path.resolve(process.env.REGISTRY_DIR) : process.cwd();
const APPS_DIR = path.join(ROOT, "apps");

function readJson(file: string): unknown {
  return JSON.parse(fs.readFileSync(file, "utf8"));
}

let sharedCache: Shared | undefined;
export function getShared(): Shared {
  sharedCache ??= sharedSchema.parse(readJson(path.join(ROOT, "shared", "shared.json")));
  return sharedCache;
}

export function getApps(): App[] {
  if (!fs.existsSync(APPS_DIR)) return [];
  return fs
    .readdirSync(APPS_DIR, { withFileTypes: true })
    .filter((d) => d.isDirectory() && !d.name.startsWith("_"))
    .map((d) => path.join(APPS_DIR, d.name, "app.json"))
    .filter((f) => fs.existsSync(f))
    .map((f) => {
      const parsed = appSchema.safeParse(readJson(f));
      if (!parsed.success) {
        throw new Error(`${path.relative(ROOT, f)}: ${parsed.error.message}`);
      }
      if (path.basename(path.dirname(f)) !== parsed.data.slug) {
        throw new Error(`${path.relative(ROOT, f)}: slug must match folder name`);
      }
      return parsed.data;
    })
    .sort((a, b) => a.name.localeCompare(b.name));
}

/** Apps listed on the public site. Archived apps keep their policy pages but drop off listings. */
export function getPublicApps(): App[] {
  return getApps().filter((a) => a.status !== "archived");
}

export function getApp(slug: string): App | undefined {
  return getApps().find((a) => a.slug === slug);
}

function readOptional(slug: string, file: string): unknown | undefined {
  const f = path.join(APPS_DIR, slug, file);
  return fs.existsSync(f) ? readJson(f) : undefined;
}

export function getKpis(slug: string): Kpis | undefined {
  const raw = readOptional(slug, "kpis.json");
  return raw ? kpiSchema.parse(raw) : undefined;
}

export function getReleases(slug: string): Release[] {
  const raw = readOptional(slug, "releases.json");
  return raw ? releaseSchema.array().parse(raw) : [];
}

export function iconPath(slug: string): string {
  return path.join(APPS_DIR, slug, "icon.png");
}

export function hasIcon(slug: string): boolean {
  return fs.existsSync(iconPath(slug));
}

/** Single contact address for every app, policy and store listing. */
export function supportEmail(): string {
  return getShared().developer.supportEmail;
}

/** Apps with a build on any Play track (testers can open the store page once opted in). */
export function onPlay(app: App): boolean {
  return ["internal", "closed", "open", "production"].includes(app.status);
}

/** On a Play testing track (not yet public). */
export function isTesting(app: App): boolean {
  return onPlay(app) && app.status !== "production";
}

/** The Google Group testers join for this app (its own, else the shared TVC group). */
export function testersFor(app: App) {
  return app.testers ?? getShared().testers;
}

/** Our step-by-step page for joining an app's test (join group → opt in → install). */
export function testPagePath(app: App): string {
  return `/apps/${app.slug}/test`;
}

/** Opt-in link for testers: the copied Play Console link if set, else Play's standard opt-in URL. */
export function playTestingUrl(app: App): string {
  return app.testUrl ?? `https://play.google.com/apps/testing/${app.packageName}`;
}

export function playStoreUrl(app: App): string {
  return `https://play.google.com/store/apps/details?id=${app.packageName}`;
}

export function appUrls(app: App) {
  const { website, domain } = getShared().developer;
  const base = `${website}/apps/${app.slug}`;
  return {
    page: base,
    privacy: `${base}/privacy`,
    terms: `${base}/terms`,
    deleteAccount: `${base}/delete-account`,
    support: `${base}/support`,
    subdomain: app.web.subdomain || app.web.vercelProject ? `https://${app.slug}.${domain}` : "",
  };
}

/** Third parties named in an app's privacy policy: its explicit list plus ones implied by platform. */
export function thirdPartiesFor(app: App) {
  const { thirdParties } = getShared();
  const ids = new Set(app.privacy.thirdParties);
  if (app.platforms.includes("android")) ids.add("google-play-services");
  return [...ids].map((id) => {
    const tp = thirdParties[id];
    if (!tp) throw new Error(`${app.slug}: unknown third party "${id}" (add it to shared/shared.json)`);
    return { id, ...tp };
  });
}

/** Readiness checks shown on the admin dashboard and enforced by `tvc check`. */
export function readiness(app: App) {
  const live = ["internal", "closed", "open", "production"].includes(app.status);
  return [
    { label: "Publishable package id (not com.example)", ok: !app.packageName.startsWith("com.example") },
    { label: "Upload key fingerprint recorded", ok: !!app.signing.uploadKeySha256 },
    {
      label: "App signing key SHA-256 (for App Links)",
      ok: !app.appLinks || !!app.signing.appSigningKeySha256,
    },
    { label: "Icon (apps/<slug>/icon.png)", ok: hasIcon(app.slug) },
    { label: "Tagline + description", ok: !!app.tagline && !!app.description },
    { label: "AdMob publisher id (ads apps)", ok: !app.privacy.ads || !!getShared().ads.admobPublisherId },
    { label: "KPIs pulled", ok: !live || !!getKpis(app.slug) },
  ];
}
