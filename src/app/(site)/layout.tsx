import { Reveal } from "@/components/home/reveal";
import { SiteFooter, SiteHeader, frame } from "@/components/site-chrome";

// Chrome for inner pages: app pages, policies, admin. Same header and frame as the homepage.
export default function SiteLayout({ children }: LayoutProps<"/">) {
  return (
    <>
      <Reveal />
      <SiteHeader
        links={[
          { label: "Apps", href: "/#apps" },
          { label: "Services", href: "/#services", wide: true },
          { label: "Privacy", href: "/privacy" },
        ]}
      />
      <main className={`${frame} flex-1 pt-12 md:pt-20`}>{children}</main>
      <SiteFooter />
    </>
  );
}
