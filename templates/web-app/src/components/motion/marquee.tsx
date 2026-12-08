import { cn } from "@/lib/utils";

// Adapted from Magic UI "marquee" (MIT, magicui.design). Pure CSS; stops under reduced motion.
export function Marquee({ children, className }: { children: React.ReactNode; className?: string }) {
  return (
    <div className={cn("group flex overflow-hidden [--gap:1rem] gap-[var(--gap)]", className)}>
      {[0, 1].map((i) => (
        <div key={i} aria-hidden={i === 1} className="flex shrink-0 items-center gap-[var(--gap)] motion-safe:animate-marquee motion-reduce:animate-none">
          {children}
        </div>
      ))}
    </div>
  );
}
