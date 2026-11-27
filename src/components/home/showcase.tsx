"use client";

import { useEffect, useRef, useState } from "react";

/**
 * One frame, three distances: a pinned frame holds one real screenshot of our own app and moves
 * closer as the reader scrolls (whole screen, then the bricks, then the ball in flight). The
 * heading arrives in two halves around the frame; a caption with the real release lands last.
 * Without script, or with reduced motion, everything shows at once at the first distance.
 */
const STAGES = [
  { scale: 1, origin: "50% 50%" },
  { scale: 1.8, origin: "50% 22%" },
  { scale: 2.6, origin: "49% 70%" },
];

export function Showcase({
  first,
  second,
  image,
  alt,
  caption,
}: {
  first: string;
  second: string;
  image: string;
  alt: string;
  caption: string;
}) {
  const [stage, setStage] = useState(0);
  const [armed, setArmed] = useState(false);
  const [open, setOpen] = useState(false);
  const track = useRef<HTMLDivElement>(null);
  const frame = useRef<HTMLDivElement>(null);

  useEffect(() => {
    if (window.matchMedia("(prefers-reduced-motion: reduce)").matches) return;
    // Arm on the next frame: the server render (no pinning) stays the no-script fallback.
    const raf = requestAnimationFrame(() => setArmed(true));
    return () => cancelAnimationFrame(raf);
  }, []);

  // Once armed: the stage follows how far the reader is through the pinned track (works for any
  // kind of scroll, jumps included), and the frame opens like a shutter the first time it is seen.
  useEffect(() => {
    if (!armed) return;
    let raf = 0;
    const update = () => {
      raf = 0;
      const el = track.current;
      if (!el) return;
      const r = el.getBoundingClientRect();
      const span = r.height - window.innerHeight;
      const progress = span > 0 ? Math.min(1, Math.max(0, -r.top / span)) : 0;
      setStage(progress < 0.3 ? 0 : progress < 0.65 ? 1 : 2);
      if (r.top < window.innerHeight * 0.7 && r.bottom > 0) setOpen(true);
    };
    const onScroll = () => {
      if (!raf) raf = requestAnimationFrame(update);
    };
    onScroll();
    window.addEventListener("scroll", onScroll, { passive: true });
    window.addEventListener("resize", onScroll);
    return () => {
      window.removeEventListener("scroll", onScroll);
      window.removeEventListener("resize", onScroll);
      cancelAnimationFrame(raf);
    };
  }, [armed]);

  const s = STAGES[stage];
  const shown = (n: number) => !armed || stage >= n;

  return (
    <div ref={track} className="relative" style={{ height: armed ? "240vh" : undefined }}>
      <div
        className={`${armed ? "sticky top-0 h-svh" : "py-24"} grid content-center justify-items-center px-[var(--margin)] font-display text-[11vw] md:text-display leading-[0.95] font-light tracking-[-0.05em]`}
      >
        {/* The heading's two halves sit above and below the frame; display:contents keeps them one h2. */}
        <h2 className="contents">
          <span className="row-start-1 block text-center">{first}</span>{" "}
          <span
            className={`relative z-10 row-start-3 mt-[0.12em] block text-center transition-[opacity,transform] duration-700 ease-out ${
              shown(1) ? "translate-y-0 opacity-100" : "translate-y-6 opacity-0"
            }`}
          >
            {second}
          </span>
        </h2>
        {/* Observed for the shutter: the frame itself is clipped to nothing until it opens, so IO can't see it. */}
        <div
          ref={frame}
          className="relative row-start-2 mt-[0.15em] flex w-full items-start justify-center font-sans text-body leading-[1.6] font-normal tracking-normal"
        >
          <div
            className="aspect-[4/5] w-[64vw] overflow-hidden bg-surface md:w-[min(24vw,52svh)]"
            style={{
              clipPath: !armed || open ? "inset(0 0 0 0)" : "inset(100% 0 0 0)",
              transition: "clip-path 1.1s cubic-bezier(0.7, 0, 0.2, 1)",
            }}
          >
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img
              src={image}
              alt={alt}
              width={720}
              height={1440}
              loading="lazy"
              className="size-full object-cover"
              style={{
                transform: `scale(${(!armed || open ? 1 : 1.12) * s.scale})`,
                transformOrigin: s.origin,
                transition: "transform 900ms cubic-bezier(0.2, 0.7, 0.2, 1)",
              }}
            />
          </div>
          <p
            className={`absolute top-0 left-[calc(50%+min(12vw,26svh)+2rem)] hidden w-[24ch] text-body transition-opacity duration-700 lg:block ${
              shown(2) ? "opacity-100" : "opacity-0"
            }`}
          >
            {caption}
          </p>
        </div>
        <p
          className={`row-start-4 mt-6 max-w-[34ch] text-center font-sans text-body leading-[1.6] font-normal tracking-normal lg:hidden ${
            shown(2) ? "opacity-100" : "opacity-0"
          } transition-opacity duration-700`}
        >
          {caption}
        </p>
      </div>
    </div>
  );
}
