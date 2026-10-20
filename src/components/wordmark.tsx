import Link from "next/link";

/** TVC wordmark: the short name set tight in the display face, full name beside it. */
export function Wordmark({ invert = false }: { invert?: boolean }) {
  return (
    <Link href="/" className="group flex items-baseline gap-2" aria-label="TVC — TheVibeCoder, home">
      <span className="font-display text-2xl font-extrabold leading-none tracking-[-0.04em] [font-stretch:80%]">
        tvc<span className="text-signal">.</span>
      </span>
      <span className={`text-sm ${invert ? "text-navy-muted" : "text-muted"} group-hover:text-current`}>
        TheVibeCoder
      </span>
    </Link>
  );
}
