import type { Metadata } from "next";
import { Newsreader } from "next/font/google";
import { getShared } from "@/lib/registry";
import "./globals.css";

// The one typeface: a news serif with optical sizes, light and tight when huge, open at text size.
const newsreader = Newsreader({
  variable: "--font-newsreader",
  subsets: ["latin"],
  axes: ["opsz"],
  style: ["normal", "italic"],
});

const { developer } = getShared();

export const metadata: Metadata = {
  metadataBase: new URL(developer.website),
  title: { default: `${developer.displayName} — independent app studio`, template: `%s · ${developer.shortName}` },
  description:
    "TVC is an independent studio that builds and ships mobile apps, and engineers products for founders end to end.",
  authors: [{ name: developer.displayName, url: developer.website }],
  openGraph: { siteName: developer.displayName, url: developer.website, type: "website" },
};

export default function RootLayout({ children }: LayoutProps<"/">) {
  return (
    <html lang="en" className={`${newsreader.variable} h-full`}>
      <body className="flex min-h-full flex-col font-sans">{children}</body>
    </html>
  );
}
