import type { App } from "@/lib/schema";
import { hasIcon } from "@/lib/registry";

export function AppIcon({ app, size = 56 }: { app: App; size?: number }) {
  if (hasIcon(app.slug)) {
    return (
      // eslint-disable-next-line @next/next/no-img-element
      <img
        src={`/app-icons/${app.slug}.png`}
        alt=""
        width={size}
        height={size}
        className="shrink-0 rounded-2xl border border-line"
      />
    );
  }
  return (
    <div
      style={{ width: size, height: size }}
      className="flex shrink-0 items-center justify-center rounded-2xl border border-line bg-card font-display text-lg text-accent-text"
    >
      {initials(app.name)}
    </div>
  );
}

function initials(name: string): string {
  const words = name.split(/\s+/).filter(Boolean);
  return (words.length > 1 ? words[0][0] + words[1][0] : name.slice(0, 2)).toUpperCase();
}

export const STATUS_LABEL: Record<App["status"], string> = {
  idea: "Idea",
  development: "In development",
  internal: "Internal testing",
  closed: "Closed testing",
  open: "Open testing",
  production: "Live",
  suspended: "Suspended",
  archived: "Archived",
};
