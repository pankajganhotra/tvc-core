import type { Metadata } from "next";
import { Bricolage_Grotesque, Newsreader } from "next/font/google";
import { getShared } from "@/lib/registry";
import "./globals.css";

// The one typeface: a news serif with optical sizes, light and tight when huge, open at text size.
const newsreader = Newsreader({
  variable: "--font-newsreader",
  subsets: ["latin"],
  axes: ["opsz"],
  style: ["normal", "italic"],
});

// The homepage's face: a grotesque with width and optical axes, loud when big, friendly at text size.
const bricolage = Bricolage_Grotesque({ variable: "--font-bricolage", subsets: ["latin"], axes: ["wdth", "opsz"] });

const { developer } = getShared();
// The site's own name: the studio's short name and its address. developer.displayName stays the legal/Play developer name.
const siteName = `${developer.shortName} — ${developer.domain}`;

export const metadata: Metadata = {
  metadataBase: new URL(developer.website),
  title: { default: siteName, template: `%s · ${developer.shortName}` },
  description:
    "TVC is an independent studio that builds and ships mobile apps, and engineers products for founders end to end.",
  authors: [{ name: developer.displayName, url: developer.website }],
  openGraph: { siteName, url: developer.website, type: "website" },
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="en" className={`${newsreader.variable} ${bricolage.variable} h-full`}>
      <body className="flex min-h-full flex-col font-sans">{children}</body>
    </html>
  );
}
