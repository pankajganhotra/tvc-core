import type { App } from "@/lib/schema";
import { hasIcon } from "@/lib/registry";

export function AppIcon({ app, size = 56 }: { app: App; size?: number }) {
  if (hasIcon(app.slug)) {
    return (
      // eslint-disable-next-line @next/next/no-img-element
      <img
        src={`/apps/${app.slug}/icon.png`}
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
      className="flex shrink-0 items-center justify-center rounded-2xl border border-line bg-card font-mono text-lg text-accent"
    >
      {app.name.slice(0, 2).toUpperCase()}
    </div>
  );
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
