import type { Metadata } from "next";
import { Bricolage_Grotesque, Geist, Geist_Mono } from "next/font/google";
import { getShared } from "@/lib/registry";
import "./globals.css";

const geistSans = Geist({
  variable: "--font-geist-sans",
  subsets: ["latin"],
});

const geistMono = Geist_Mono({
  variable: "--font-geist-mono",
  subsets: ["latin"],
});

const bricolage = Bricolage_Grotesque({
  variable: "--font-bricolage",
  subsets: ["latin"],
  axes: ["opsz", "wdth"],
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
    <html
      lang="en"
      className={`${geistSans.variable} ${geistMono.variable} ${bricolage.variable} h-full antialiased`}
    >
      <body className="flex min-h-full flex-col font-sans">{children}</body>
    </html>
  );
}
