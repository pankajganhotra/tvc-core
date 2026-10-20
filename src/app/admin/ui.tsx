import type { App, Kpis } from "@/lib/schema";

export const pct = (v: number | null | undefined) => (v == null ? "—" : `${(v * 100).toFixed(2)}%`);
export const num = (v: number | null | undefined) => (v == null ? "—" : v.toLocaleString("en-US"));

export function Stat({
  label,
  value,
  tone,
}: {
  label: string;
  value: string;
  tone?: "ok" | "bad";
}) {
  return (
    <div className="rounded-xl border border-line bg-card p-4">
      <div className="text-xs uppercase tracking-wider text-muted">{label}</div>
      <div
        className={`mt-1 font-mono text-2xl ${toneClass(tone)}`}
      >
        {value}
      </div>
    </div>
  );
}

/** Tone for a KPI vs its target: lower is better for rates, higher for rating. */
export function tone(app: App, kpis: Kpis | undefined, metric: "rating" | "crashRate" | "anrRate") {
  const v =
    metric === "rating" ? kpis?.reviews?.average : metric === "crashRate" ? kpis?.vitals?.crashRate : kpis?.vitals?.anrRate;
  if (v == null) return undefined;
  const target = app.kpiTargets[metric];
  const good = metric === "rating" ? v >= target : v <= target;
  return good ? "ok" : "bad";
}

export const toneClass = (t: "ok" | "bad" | undefined) =>
  t === "bad" ? "text-bad" : t === "ok" ? "text-ok" : "";

export function Sparkline({ points }: { points: number[] }) {
  if (points.length < 2) return null;
  const w = 240;
  const h = 48;
  const max = Math.max(...points, 1);
  const d = points
    .map((p, i) => `${i === 0 ? "M" : "L"}${((i / (points.length - 1)) * w).toFixed(1)},${(h - (p / max) * h).toFixed(1)}`)
    .join(" ");
  return (
    <svg viewBox={`0 0 ${w} ${h}`} className="h-12 w-full" role="img" aria-label="Daily installs">
      <path d={d} fill="none" stroke="var(--accent)" strokeWidth="2" />
    </svg>
  );
}

export function Check({ ok, label }: { ok: boolean; label: string }) {
  return (
    <li className="flex items-center gap-2 text-sm">
      <span className={ok ? "text-ok" : "text-bad"}>{ok ? "✓" : "✗"}</span>
      {label}
    </li>
  );
}
