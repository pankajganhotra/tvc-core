import type { App, Kpis, Release } from "@/lib/schema";

/** One centred column for bar and canvas: 1152px of content plus 24px gutters, 16px on a phone. */
export const column = "mx-auto w-full max-w-[1200px] px-4 md:px-6";

export const pct = (v: number | null | undefined) => (v == null ? "—" : `${(v * 100).toFixed(2)}%`);
export const num = (v: number | null | undefined) => (v == null ? "—" : v.toLocaleString("en-US"));

const dayFmt = new Intl.DateTimeFormat("en-GB", { day: "numeric", month: "short", timeZone: "UTC" });
const stampFmt = new Intl.DateTimeFormat("en-GB", { day: "numeric", month: "short", hour: "2-digit", minute: "2-digit", timeZone: "UTC" });
export const day = (iso: string) => dayFmt.format(new Date(iso));
export const stamp = (iso: string) => `${stampFmt.format(new Date(iso))} UTC`;

/** Play's tracks in order, with the app status that means "this is the furthest track". */
export const LADDER = [
  { status: "development", label: "In development", track: null },
  { status: "internal", label: "Internal", track: "internal" },
  { status: "closed", label: "Closed", track: "alpha" },
  { status: "open", label: "Open", track: "beta" },
  { status: "production", label: "Live", track: "production" },
] as const;

export const TRACK_LABEL: Record<string, string> = { internal: "Internal", alpha: "Closed", beta: "Open", production: "Live" };

/** Index of the app's status on the ladder; -1 for idea, suspended or archived. */
export const rung = (app: App) => LADDER.findIndex((r) => r.status === app.status);

/** The latest completed release on each track. */
export function latestByTrack(releases: Release[]) {
  const out: Record<string, Release> = {};
  for (const r of releases) if (r.status === "completed") out[r.track] = r;
  return out;
}

/** Tone for a KPI vs its target: lower is better for rates, higher for rating. */
export function tone(app: App, kpis: Kpis | undefined, metric: "rating" | "crashRate" | "anrRate"): "ok" | "bad" | undefined {
  const v =
    metric === "rating" ? kpis?.reviews?.average : metric === "crashRate" ? kpis?.vitals?.crashRate : kpis?.vitals?.anrRate;
  if (v == null) return undefined;
  const target = app.kpiTargets[metric];
  const good = metric === "rating" ? v >= target : v <= target;
  return good ? "ok" : "bad";
}

export const toneClass = (t: "ok" | "bad" | undefined) => (t === "bad" ? "text-bad" : "");

/** A pull error in plain words, plus the console link Google put in it when there is one. */
export function pullProblem(error: string) {
  const link = error.match(/https:\/\/console\.developers\.google\.com\/\S+?(?=\s|"|$)/)?.[0];
  const project = error.match(/project (\d+)/)?.[1];
  if (/Reporting API has not been used|is disabled/.test(error)) {
    return { text: `the Play Developer Reporting API is off${project ? ` for project ${project}` : ""}`, link };
  }
  return { text: error.split("\n")[0].slice(0, 120), link };
}

export function Pill({ children, tone }: { children: React.ReactNode; tone?: "pos" | "neg" }) {
  const c = tone === "pos" ? "bg-pill-pos text-data" : tone === "neg" ? "bg-pill-neg text-bad" : "bg-surface-2 text-muted";
  return <span className={`inline-flex h-5 flex-none items-center rounded-full px-2 text-[12px] font-medium whitespace-nowrap ${c}`}>{children}</span>;
}

/** A card: one lightness step above the ground, no border, no shadow. */
export function Card({
  title,
  aside,
  footer,
  children,
  className = "",
}: {
  title: string;
  aside?: React.ReactNode;
  /** Pinned to the card's foot, so a card stretched to its row-mate ends on its action, not on a hole. */
  footer?: React.ReactNode;
  children: React.ReactNode;
  className?: string;
}) {
  return (
    <section className={`flex flex-col rounded-2xl bg-surface p-5 ${className}`}>
      <div className="flex items-baseline justify-between gap-4">
        <h2 className="text-[16px] font-semibold">{title}</h2>
        {aside && <div className="text-faint">{aside}</div>}
      </div>
      <div className="mt-4">{children}</div>
      {footer && <div className="mt-auto pt-4 text-[13px] text-faint">{footer}</div>}
    </section>
  );
}

/** Label-value rows inside a card. */
export function Field({ k, v, mono }: { k: string; v: string; mono?: boolean }) {
  return (
    <div className="grid gap-1 py-2 sm:grid-cols-[160px_1fr] sm:gap-4">
      <dt className="text-muted">{k}</dt>
      <dd className={`min-w-0 [overflow-wrap:anywhere] ${mono ? "font-mono text-[13px]" : ""} ${v ? "" : "text-faint"}`}>{v || "—"}</dd>
    </div>
  );
}
