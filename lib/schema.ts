import { z } from "zod";

export const STATUSES = [
  "idea",
  "development",
  "internal",
  "closed",
  "open",
  "production",
  "suspended",
  "archived",
] as const;

const sha = z
  .string()
  .regex(/^([0-9A-F]{2}:){19,31}[0-9A-F]{2}$/, "colon-separated uppercase hex fingerprint");

export const sharedSchema = z.object({
  developer: z.object({
    name: z.string(),
    shortName: z.string(),
    displayName: z.string(),
    domain: z.string(),
    website: z.url(),
    supportEmail: z.email(),
    address: z.string().default(""),
    governingLaw: z.string().default(""),
  }),
  social: z.object({ instagram: z.url().optional() }).default({}),
  android: z.object({
    packagePrefix: z.string(),
    keysDir: z.string(),
    keychainService: z.string(),
    certDname: z.string(),
  }),
  playConsole: z.object({
    developerId: z.string().default(""),
    serviceAccountKey: z.string(),
    statsBucket: z.string().default(""),
    defaultTrack: z.string().default("internal"),
    testerGroups: z.array(z.email()).default([]),
  }),
  ads: z.object({ admobPublisherId: z.string().default("") }),
  // One Google Group gives testers access to every TVC app's testing track.
  testers: z.object({ group: z.email(), joinUrl: z.url() }),
  policy: z.object({
    effectiveDate: z.iso.date(),
    minimumAge: z.number().int(),
    deletionResponseDays: z.number().int(),
  }),
  thirdParties: z.record(
    z.string(),
    z.object({ name: z.string(), purpose: z.string(), policyUrl: z.url() }),
  ),
});

export const appSchema = z.object({
  slug: z.string().regex(/^[a-z0-9]+(-[a-z0-9]+)*$/),
  name: z
    .string()
    .min(1)
    .max(30)
    .regex(/^([A-Z0-9][A-Za-z0-9'&+.]*)( [A-Z0-9][A-Za-z0-9'&+.]*)*$/, 'Title Case, e.g. "Kafila Run"'),
  packageName: z.string().regex(/^[a-z][a-z0-9_]*(\.[a-z][a-z0-9_]*)+$/),
  status: z.enum(STATUSES),
  tagline: z.string().max(80).default(""),
  description: z.string().default(""),
  category: z.string().default(""),
  platforms: z.array(z.enum(["android", "ios", "web"])).default(["android"]),
  repo: z.string().default(""),
  localPath: z.string().default(""),
  // Play Console → Test and release → Internal testing → Testers → "Copy link".
  testUrl: z.url().optional(),
  // Play internal app sharing link (`./tvc share <slug> --aab …`): direct install, no review.
  quickInstallUrl: z.url().optional(),
  // Google Group on this app's closed track; defaults to shared.testers.
  testers: z.object({ group: z.email(), joinUrl: z.url() }).optional(),
  privacy: z.object({
    accounts: z.boolean().default(false),
    ads: z.boolean().default(false),
    analytics: z.boolean().default(false),
    crashReporting: z.boolean().default(false),
    purchases: z.boolean().default(false),
    childDirected: z.boolean().default(false),
    dataCollected: z
      .array(
        z.object({
          type: z.string(),
          purpose: z.string(),
          shared: z.boolean().default(false),
          optional: z.boolean().default(false),
        }),
      )
      .default([]),
    thirdParties: z.array(z.string()).default([]),
    /** Where Delete account lives in the app, e.g. "Settings"; the delete-account page defaults to "Settings → Account". */
    deleteInApp: z.string().optional(),
    extra: z.string().default(""),
  }),
  signing: z
    .object({
      keyAlias: z.string().optional(),
      uploadKeySha1: sha.optional(),
      uploadKeySha256: sha.optional(),
      appSigningKeySha256: sha.optional(),
      createdAt: z.string().optional(),
    })
    .default({}),
  appLinks: z.boolean().default(false),
  web: z
    .object({
      subdomain: z.boolean().default(false),
      vercelProject: z.string().default(""),
      url: z.string().default(""),
      appProject: z.string().default(""),
      appUrl: z.union([z.literal(""), z.url()]).default(""),
    })
    .default({ subdomain: false, vercelProject: "", url: "", appProject: "", appUrl: "" }),
  kpiTargets: z
    .object({
      rating: z.number().default(4.3),
      crashRate: z.number().default(0.0109),
      anrRate: z.number().default(0.0047),
    })
    .default({ rating: 4.3, crashRate: 0.0109, anrRate: 0.0047 }),
});

export const kpiSchema = z.object({
  fetchedAt: z.string(),
  reviews: z
    .object({
      count: z.number(),
      average: z.number().nullable(),
      latest: z.array(
        z.object({ stars: z.number(), author: z.string(), text: z.string(), at: z.string() }),
      ),
    })
    .optional(),
  vitals: z
    .object({
      crashRate: z.number().nullable(),
      anrRate: z.number().nullable(),
      window: z.string(),
    })
    .optional(),
  installs: z
    .object({
      month: z.string(),
      dailyUserInstalls: z.number().nullable(),
      dailyUserUninstalls: z.number().nullable(),
      activeDevices: z.number().nullable(),
      series: z.array(z.object({ date: z.string(), installs: z.number() })),
    })
    .optional(),
  errors: z.array(z.string()).default([]),
});

export const releaseSchema = z.object({
  at: z.string(),
  track: z.string(),
  versionCode: z.string(),
  status: z.string(),
  notes: z.string().default(""),
});

export type Shared = z.infer<typeof sharedSchema>;
export type App = z.infer<typeof appSchema>;
export type Kpis = z.infer<typeof kpiSchema>;
export type Release = z.infer<typeof releaseSchema>;
