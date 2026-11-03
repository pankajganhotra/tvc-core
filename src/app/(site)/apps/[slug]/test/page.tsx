import type { Metadata } from "next";
import { notFound } from "next/navigation";
import { button } from "@/components/site-chrome";
import { getApp, getApps, isTesting, playStoreUrl, playTestingUrl, supportEmail, testersFor } from "@/lib/registry";
import { loadApp, PolicyShell } from "../shared";

export const dynamicParams = false;
export const generateStaticParams = () => getApps().filter(isTesting).map((a) => ({ slug: a.slug }));

export async function generateMetadata({ params }: PageProps<"/apps/[slug]/test">): Promise<Metadata> {
  const app = getApp((await params).slug);
  return { title: `Test ${app?.name}` };
}

// Closed tests only admit members of the track's Google Groups, so external testers must
// join the group before Play's opt-in page stops saying "App not available".
export default async function TestPage({ params }: PageProps<"/apps/[slug]/test">) {
  const app = await loadApp(params);
  if (!isTesting(app)) notFound();
  const testers = testersFor(app);
  // `!` beats the `.policy a` link styling from PolicyShell.
  const btn = `${button} mt-2 bg-accent !text-accent-ink !no-underline hover:bg-ink hover:!text-bg`;
  const ext = { target: "_blank", rel: "noopener noreferrer" } as const;
  const steps = [
    {
      title: "Join the testers group",
      body: <p>Joining the group is what gives your account access. It&rsquo;s free and you can leave anytime.</p>,
      action: { label: `Join the ${app.name} testers group`, href: testers.joinUrl },
    },
    {
      title: "Become a tester",
      body: (
        <p>
          Open Google Play&rsquo;s test page and tap <strong>Become a tester</strong>. If it says &ldquo;App not
          available&rdquo;, joining the group isn&rsquo;t finished yet or is still processing: wait a few minutes,
          try again, and check the account shown in the top-right corner.
        </p>
      ),
      action: { label: "Become a tester", href: playTestingUrl(app) },
    },
    {
      title: "Install on your phone",
      body: (
        <>
          <p>
            Open this on your <strong>Android phone</strong> so it launches the Play Store app. Test versions
            don&rsquo;t have a public web page, so on a computer, or before Google activates your access, Play shows
            &ldquo;The requested URL was not found&rdquo;. Activation usually takes a few minutes but can take a few
            hours after you become a tester.
          </p>
          <p>
            Still not showing? In the Play Store app, tap your profile picture and check you&rsquo;re on the same
            Google account you used to join.
          </p>
        </>
      ),
      action: { label: `Open ${app.name} in the Play Store`, href: playStoreUrl(app) },
    },
  ];

  return (
    <PolicyShell app={app} title={`Test ${app.name} on Google Play`}>
      <p>
        {app.name} is in testing. Use the <strong>same Google account</strong> as the Play Store on your Android phone
        for every step.
      </p>

      <ol className="mt-10 space-y-12">
        {steps.map((s) => (
          <li key={s.title}>
            <h2>{s.title}</h2>
            {s.body}
            <p>
              <a href={s.action.href} className={btn} {...ext}>
                {s.action.label}
              </a>
            </p>
          </li>
        ))}
      </ol>

      {app.quickInstallUrl && (
        <>
          <h2 id="quick-install" className="!mt-16">Can&rsquo;t wait? Quick install</h2>
          <p>
            Install the latest test build directly, no group needed. One-time setup on your phone: Play Store, then your
            profile picture, Settings, About, and tap <strong>Play Store version</strong> seven times. Then go to
            Settings, General, Developer options and turn on <strong>Internal app sharing</strong>. Quick-install
            builds can&rsquo;t update to the Play Store version later without reinstalling.
          </p>
          <p>
            <a href={app.quickInstallUrl} className={btn} {...ext}>
              Quick install {app.name}
            </a>
          </p>
        </>
      )}

      <h2 className="!mt-16">Stuck?</h2>
      <p>
        Email <a href={`mailto:${supportEmail()}?subject=${encodeURIComponent(`${app.name} testing`)}`}>{supportEmail()}</a>{" "}
        with the Google account you used and we&rsquo;ll add you directly.
      </p>
    </PolicyShell>
  );
}
