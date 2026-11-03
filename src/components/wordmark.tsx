import Link from "next/link";

/** TVC wordmark: the short name in the text face with the mark's red dot. */
export function Wordmark() {
  return (
    <Link href="/" className="font-display text-lead leading-none font-medium tracking-[-0.03em]" aria-label="TVC — thevibecoder.co.in, home" title="TVC — thevibecoder.co.in">
      tvc<span className="text-accent-text">.</span>
    </Link>
  );
}
