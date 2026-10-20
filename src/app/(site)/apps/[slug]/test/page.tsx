import type { Metadata } from "next";
import { notFound } from "next/navigation";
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
  const btn = "inline-block rounded-lg bg-accent px-4 py-2 text-sm font-medium !text-white !no-underline";
  const ext = { target: "_blank", rel: "noopener noreferrer" } as const;

  return (
    <PolicyShell app={app} title={`Test ${app.name} on Google Play`}>
      <p>
        {app.name} is in testing. Use the <strong>same Google account</strong> as the Play Store on your Android phone
        for every step.
      </p>

      <h2>1. Join the testers group</h2>
      <p>Joining the group is what gives your account access. It&rsquo;s free and you can leave anytime.</p>
      <p>
        <a href={testers.joinUrl} className={btn} {...ext}>Join the {app.name} testers group</a>
      </p>

      <h2>2. Become a tester</h2>
      <p>
        Open Google Play&rsquo;s test page and tap <strong>Become a tester</strong>. If it says &ldquo;App not
        available&rdquo;, step 1 isn&rsquo;t finished yet or is still processing — wait a few minutes and try again,
        and check the account shown in the top-right corner.
      </p>
      <p>
        <a href={playTestingUrl(app)} className={btn} {...ext}>Become a tester</a>
      </p>

      <h2>3. Install on your phone</h2>
      <p>
        Open this on your <strong>Android phone</strong> so it launches the Play Store app. Test versions don&rsquo;t
        have a public web page, so on a computer — or before Google activates your access — Play shows &ldquo;The
        requested URL was not found&rdquo;. Activation usually takes a few minutes but can take a few hours after
        step 2.
      </p>
      <p>
        <a href={playStoreUrl(app)} className={btn} {...ext}>Open {app.name} in the Play Store</a>
      </p>
      <p>
        Still not showing? In the Play Store app, tap your profile picture and check you&rsquo;re on the same Google
        account you used in steps 1 and 2.
      </p>

      {app.quickInstallUrl && (
        <>
          <h2 id="quick-install">Can&rsquo;t wait? Quick install</h2>
          <p>
            Install the latest test build directly, no group needed. One-time setup on your phone: Play Store →
            profile picture → Settings → About → tap <strong>Play Store version</strong> 7 times, then Settings →
            General → Developer options → turn on <strong>Internal app sharing</strong>. Quick-install builds
            can&rsquo;t update to the Play Store version later without reinstalling.
          </p>
          <p>
            <a href={app.quickInstallUrl} className={btn} {...ext}>Quick install {app.name}</a>
          </p>
        </>
      )}

      <h2>Stuck?</h2>
      <p>
        Email <a href={`mailto:${supportEmail()}?subject=${encodeURIComponent(`${app.name} testing`)}`}>{supportEmail()}</a>{" "}
        with the Google account you used and we&rsquo;ll add you directly.
      </p>
    </PolicyShell>
  );
}
