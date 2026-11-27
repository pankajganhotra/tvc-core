// Studio profile copy for the homepage. Carried over from the folio site (~/Projects/folio,
// lib/constants/*), which this page replaces as www.thevibecoder.co.in.

export const founder = {
  name: "Pankaj Ganhotra",
  role: "Senior full-stack engineer",
  years: 6,
  location: "India, working remotely",
};

export const proof = [
  { value: "6+", label: "years shipping to production" },
  { value: "23", label: "client products delivered" },
  { value: "99.95%", label: "uptime across services we own" },
  { value: "100 ms", label: "p95 budget on hot paths" },
];

export const services = [
  {
    id: "mobile-apps",
    title: "Mobile apps, store to release",
    tagline: "Flutter and Android apps taken all the way to Google Play.",
    detail: "Design, build, signing, store listing, policy pages and the release pipeline, on the same setup our own apps ship on.",
  },
  {
    id: "product-engineering",
    title: "Product engineering",
    tagline: "From a Figma frame to a running, observed service.",
    detail: "Architecture, schema, UI, API and deployment, owned end to end. Auth, RBAC, audit and observability included.",
  },
  {
    id: "realtime-systems",
    title: "Realtime and event-driven systems",
    tagline: "Sub-second feedback as a first-class requirement.",
    detail: "WebSocket fan-out, queue-backed pipelines, presence, live order books and multiplayer state, built for backpressure.",
  },
  {
    id: "web3",
    title: "Web3 and on-chain integrations",
    tagline: "Wallet flows, signing and contract reads, without the cult.",
    detail: "EVM and Solana integrations inside product UX that people who don't care about crypto can actually finish.",
  },
  {
    id: "audit",
    title: "Architecture audit and rescue",
    tagline: "A second pair of eyes on the part that's hurting.",
    detail: "A week with your team and your code, ending in a written memo: performance, security, scale and the one decision worth revisiting.",
  },
];

export const work = [
  {
    id: "trading-platform",
    title: "Crypto trading and investment platform",
    sector: "Fintech",
    years: "2025–26",
    outcome: "Live market data, order tickets and portfolio analytics behind permissions assembled at runtime, per role and per feature.",
    stack: ["Next.js", "NestJS", "PostgreSQL", "Redis", "Socket.io"],
  },
  {
    id: "web3-gaming",
    title: "Web3 gaming platform",
    sector: "Gaming",
    years: "2023–25",
    outcome: "Solana wallet sign-in, in-house Phaser and Pixi games on RGS math models, and analytics for operators.",
    stack: ["Next.js", "NestJS", "Solana", "Phaser", "Pixi.js"],
  },
  {
    id: "telemed",
    title: "Tele-medicine consultation suite",
    sector: "Healthcare",
    years: "2021–23",
    outcome: "Admin, doctor and patient portals on one design system, with WebRTC video visits and digital prescriptions.",
    stack: ["React", "Node.js", "WebRTC", "MongoDB"],
  },
  {
    id: "analytics",
    title: "Behavioural analytics platform",
    sector: "Analytics",
    years: "2020–21",
    outcome: "A lightweight tracker SDK and batched ingestion feeding heatmaps, funnels and session replay at high event volume.",
    stack: ["MERN", "Redis", "Custom SDK"],
  },
  {
    id: "erp-cms",
    title: "Enterprise CMS and college ERP",
    sector: "Education",
    years: "2019–21",
    outcome: "Enrollment, grading and reporting automated across departments, replacing manual spreadsheets.",
    stack: ["MongoDB", "Express", "React", "Node.js"],
  },
];

/** Services as the homepage's colour fields: a short phrase, then what it covers. */
export const serviceFields = [
  {
    id: "mobile-apps",
    phrase: "Apps, store to release.",
    detail:
      "Flutter and Android apps taken all the way to Google Play: design, build, signing, store listing, policy pages and the release pipeline our own apps ship on.",
  },
  {
    id: "product-engineering",
    phrase: "Products, end to end.",
    detail:
      "From a Figma frame to a running, observed service. Architecture, schema, UI, API and deployment, with sign-in, roles, audit trails and wallet flows built in.",
  },
  {
    id: "realtime-systems",
    phrase: "Realtime, under load.",
    detail:
      "WebSocket fan-out, queue-backed pipelines, presence, live order books and multiplayer state, built for backpressure from the first commit.",
  },
  {
    id: "audit",
    phrase: "A second pair of eyes.",
    detail:
      "A week with your team and your code, ending in a written memo on performance, security and scale, and the one decision worth revisiting.",
  },
] as const;

/** The weekly loop drawn as one bar; `weight` is how long each stage really takes. */
export const processStages = [
  { title: "Frame the problem", duration: "Two or three days", weight: 1, detail: "We narrow the scope to the part of the product the metric depends on." },
  { title: "Architect and prototype", duration: "The first week", weight: 2, detail: "A working prototype, contracts and a real environment." },
  { title: "Build in tight loops", duration: "Weekly, until launch", weight: 6, detail: "Weekly increments, instrumented end to end." },
  { title: "Ship and harden", duration: "The last week", weight: 2, detail: "Performance budgets, roles and CI/CD go in before launch." },
] as const;

export const process = [
  { title: "Frame the problem", detail: "A short discovery that narrows the scope to the part of the platform the metric depends on." },
  { title: "Architect and prototype", detail: "A tight architecture sketch, contracts and a working prototype within the first week." },
  { title: "Build in tight loops", detail: "Weekly increments, instrumented end to end, with a real environment from day one." },
  { title: "Ship and harden", detail: "Performance budgets, observability, RBAC and CI/CD go in before launch." },
];

export const engagements = [
  {
    id: "sprint",
    name: "Sprint",
    cadence: "1–3 weeks",
    bestFor: "A specific surface, audit or rescue.",
    includes: ["Daily async update", "One weekly call", "Written memo at close", "Code, infra or both"],
    starts: "from $4.5k",
  },
  {
    id: "embed",
    name: "Embed",
    cadence: "1–3 months",
    bestFor: "A 0→1 product, or shipping a feature line.",
    includes: ["Full-stack ownership", "Architecture and implementation", "Pairing with your engineers", "On-call in an agreed window"],
    starts: "from $14k / month",
  },
  {
    id: "fractional",
    name: "Fractional lead",
    cadence: "Ongoing",
    bestFor: "Teams without a senior engineering anchor.",
    includes: ["2–3 days a week", "Roadmap, hiring, code review", "Architecture decisions", "Technical voice with stakeholders"],
    starts: "from $9k / month",
  },
];
