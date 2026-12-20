import { cn } from "@/lib/utils";

// Animated gradient text in the style of Magic UI "animated-gradient-text" (MIT). Uses --primary only.
// Use on one headline at most, never on transactional surfaces.
export function GradientText({ children, className }: { children: React.ReactNode; className?: string }) {
  return (
    <span
      className={cn(
        "bg-[linear-gradient(90deg,var(--primary),var(--foreground),var(--primary))] bg-[length:200%_auto] bg-clip-text text-transparent motion-safe:animate-[gradient-shift_6s_linear_infinite]",
        className,
      )}
    >
      {children}
    </span>
  );
}
