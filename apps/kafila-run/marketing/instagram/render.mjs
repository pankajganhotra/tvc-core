#!/usr/bin/env node
// Renders posts.json into Instagram-ready images (and reels) using headless Chrome + ffmpeg.
// Usage: node render.mjs [postId ...]   (no args = everything)
import { execFileSync } from "node:child_process";
import { mkdirSync, readFileSync, rmSync, writeFileSync } from "node:fs";
import { dirname, join } from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";

const here = dirname(fileURLToPath(import.meta.url));
const assets = pathToFileURL(join(here, "assets")).href;
const outDir = join(here, "out");
const tmpDir = join(here, ".build");
const chrome = process.env.CHROME ?? "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome";
const spec = JSON.parse(readFileSync(join(here, "posts.json"), "utf8"));
const only = new Set(process.argv.slice(2));

const POST = { w: 1080, h: 1350 };
const TALL = { w: 1080, h: 1920 };
const REEL_SECONDS = 2.2;

// "Lead the *march*" -> orange accent on the starred words.
const md = (s = "") =>
  s.replace(/[&<>]/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;" })[c]).replace(/\*(.+?)\*/g, "<em>$1</em>");

const css = (size) => `
@font-face { font-family: Fredoka; src: url(${assets}/Fredoka.ttf); font-weight: 300 700; }
:root { --bg: #1a1d21; --road: #24272c; --ink: #f2eee6; --muted: #a9adb3; --orange: #ee7408; --teal: #1fa191; }
* { box-sizing: border-box; margin: 0; }
html, body { width: ${size.w}px; height: ${size.h}px; overflow: hidden; }
body { font-family: Fredoka, sans-serif; color: var(--ink); background:
  radial-gradient(900px 700px at 0% 0%, #1f3a36 0%, transparent 70%),
  radial-gradient(900px 600px at 100% 100%, #3a2412 0%, transparent 70%), var(--bg); position: relative; }
em { font-style: normal; color: var(--orange); }
.kicker { font-size: 34px; font-weight: 600; letter-spacing: .14em; text-transform: uppercase; color: var(--teal); }
h1 { font-weight: 700; line-height: 1.02; letter-spacing: -.01em; }
.sub { color: var(--muted); font-weight: 400; }
.brand { position: absolute; left: 0; right: 0; bottom: 48px; display: flex; justify-content: center; align-items: center; gap: 16px;
  font-size: 28px; font-weight: 500; color: var(--muted); letter-spacing: .06em; }
.brand img { width: 44px; height: 44px; border-radius: 11px; }
.screen { border-radius: 44px; overflow: hidden; border: 10px solid #0f1113; box-shadow: 0 40px 120px #000a, 0 0 0 2px #ffffff14; }
.screen img { width: 100%; height: 100%; object-fit: cover; display: block; }
.glow { box-shadow: 0 0 160px #ee740866, 0 30px 80px #000a; }
`;

const brand = () => `<div class="brand"><img src="${assets}/icon.png">KAFILA RUN · @${spec.account}</div>`;

const layouts = {
  icon: (s) => `
    <div style="height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;gap:40px;padding:0 90px 80px">
      <div class="kicker">${md(s.kicker)}</div>
      <img src="${assets}/icon.png" class="glow" style="width:360px;height:360px;border-radius:84px">
      <h1 style="font-size:112px">${md(s.title)}</h1>
      <div class="sub" style="font-size:52px">${md(s.sub)}</div>
    </div>${brand()}`,

  hero: (s) => `
    <div style="text-align:center;padding:90px 70px 0">
      <div class="kicker">${md(s.kicker)}</div>
      <h1 style="font-size:96px;margin-top:18px">${md(s.title)}</h1>
      <div class="sub" style="font-size:44px;margin-top:18px">${md(s.sub)}</div>
    </div>
    <div class="screen" style="position:absolute;left:50%;transform:translateX(-50%);top:450px;width:600px;height:1000px">
      <img src="${assets}/${s.shot}" style="object-position:${s.pos ?? "50% 85%"}">
    </div>`,

  big: (s) => `
    <img src="${assets}/${s.shot}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;opacity:.18;filter:blur(2px)">
    <div style="position:relative;height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;padding:0 80px 90px">
      <div class="kicker">${md(s.kicker)}</div>
      <div style="font-size:420px;font-weight:700;line-height:.9;color:var(--orange);text-shadow:0 0 120px #ee740877">${md(s.big)}</div>
      <h1 style="font-size:104px;margin-top:10px">${md(s.title)}</h1>
      <div class="sub" style="font-size:40px;margin-top:34px">${md(s.sub)}</div>
    </div>${brand()}`,

  list: (s) => `
    <div style="padding:130px 110px 0">
      <div class="kicker">${md(s.kicker)}</div>
      <h1 style="font-size:116px;margin:22px 0 70px">${md(s.title)}</h1>
      ${s.items.map((t) => `
        <div style="display:flex;align-items:center;gap:34px;font-size:58px;font-weight:500;padding:26px 0;border-top:2px solid #ffffff14">
          <span style="width:64px;height:64px;border-radius:50%;background:var(--teal);display:grid;place-items:center;font-size:40px;color:#0f1113;flex:none">✓</span>${md(t)}
        </div>`).join("")}
    </div>${brand()}`,

  cta: (s) => `
    <div style="height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;gap:44px;padding:0 90px 90px">
      ${s.kicker ? `<div class="kicker">${md(s.kicker)}</div>` : ""}
      <img src="${assets}/icon.png" class="glow" style="width:260px;height:260px;border-radius:60px">
      <h1 style="font-size:110px">${md(s.title)}</h1>
      <div class="sub" style="font-size:44px">${md(s.sub)}</div>
      <div style="background:var(--orange);color:#fff;font-weight:700;font-size:50px;padding:30px 72px;border-radius:999px;box-shadow:0 20px 60px #ee740855">LINK IN BIO</div>
    </div>`,

  meme: (s) => `
    <div class="screen" style="position:absolute;right:70px;top:120px;width:470px;height:1110px">
      <img src="${assets}/${s.shot}" style="object-position:50% 60%">
    </div>
    <div style="position:absolute;left:80px;top:240px;width:470px;display:flex;flex-direction:column;gap:240px">
      <div><h1 style="font-size:104px">${md(s.top)}</h1><div class="sub" style="font-size:50px;margin-top:16px">${md(s.topNote)}</div></div>
      <div><h1 style="font-size:104px"><em>${md(s.bottom)}</em></h1><div class="sub" style="font-size:50px;margin-top:16px">${md(s.bottomNote)}</div></div>
    </div>`,

  // Reels and stories keep text in the top third: IG's own UI covers the bottom ~420px and the right edge.
  // at:"low" moves the caption under in-game UI (e.g. the game-over panel) instead of on top of it.
  reel: (s) => `
    <img src="${assets}/${s.shot}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;object-position:50% 100%">
    <div style="position:absolute;inset:0;background:${s.at === "low"
      ? "linear-gradient(transparent 52%, #000c 64%, #000c 78%, transparent 92%)"
      : "linear-gradient(#000c 0%, #0008 26%, transparent 46%)"}"></div>
    <h1 style="position:absolute;top:${s.at === "low" ? 1260 : 250}px;left:80px;right:80px;text-align:center;font-size:104px;text-shadow:0 6px 30px #000">${md(s.title)}</h1>`,

  reelEnd: (s) => `
    <div style="height:100%;display:flex;flex-direction:column;align-items:center;justify-content:center;text-align:center;gap:50px;padding:0 90px 300px">
      <img src="${assets}/icon.png" class="glow" style="width:380px;height:380px;border-radius:88px">
      <h1 style="font-size:140px">${md(s.title)}</h1>
      <div class="sub" style="font-size:54px">${md(s.sub)}</div>
    </div>`,

  story: (s) => `
    <img src="${assets}/${s.shot}" style="position:absolute;inset:0;width:100%;height:100%;object-fit:cover;object-position:50% 100%;opacity:.55">
    <div style="position:absolute;inset:0;background:linear-gradient(#000d 0%, #0006 40%, #0008 100%)"></div>
    <h1 style="position:absolute;top:300px;left:80px;right:80px;text-align:center;font-size:130px;text-shadow:0 6px 30px #000">${md(s.title)}</h1>
    <div style="position:absolute;top:760px;left:50%;transform:translateX(-50%);width:760px;height:300px;border:4px dashed #ffffff40;border-radius:40px"></div>`,
};

const sizeFor = (layout) => (["reel", "reelEnd", "story"].includes(layout) ? TALL : POST);

function shoot(slide, file) {
  const size = sizeFor(slide.layout);
  const html = join(tmpDir, file.replace(/\.png$/, ".html"));
  writeFileSync(html, `<!doctype html><meta charset="utf-8"><style>${css(size)}</style><body>${layouts[slide.layout](slide)}</body>`);
  execFileSync(chrome, [
    "--headless=new", "--disable-gpu", "--hide-scrollbars", "--force-device-scale-factor=1",
    "--allow-file-access-from-files", "--virtual-time-budget=4000",
    `--window-size=${size.w},${size.h}`, `--screenshot=${join(outDir, file)}`, pathToFileURL(html).href,
  ], { stdio: "ignore" });
  return join(outDir, file);
}

function reel(frames, file) {
  const fps = 30, n = Math.round(REEL_SECONDS * fps);
  // One still per input: zoompan expands each into n frames, so the inputs must not loop.
  const inputs = frames.flatMap((f) => ["-i", f]);
  // Gentle push-in on each frame, hard cuts between them (cuts read faster on Reels than crossfades).
  const zoom = frames.map((_, i) =>
    `[${i}:v]scale=2160:3840,zoompan=z='min(zoom+0.0009,1.06)':x='iw/2-(iw/zoom/2)':y='ih/2-(ih/zoom/2)':d=${n}:s=1080x1920:fps=${fps},setsar=1[v${i}]`);
  const filter = `${zoom.join(";")};${frames.map((_, i) => `[v${i}]`).join("")}concat=n=${frames.length}:v=1:a=0,format=yuv420p[out]`;
  execFileSync("ffmpeg", ["-y", "-loglevel", "error", ...inputs, "-filter_complex", filter, "-map", "[out]",
    "-c:v", "libx264", "-preset", "slow", "-crf", "18", "-movflags", "+faststart", join(outDir, file)]);
}

mkdirSync(outDir, { recursive: true });
mkdirSync(tmpDir, { recursive: true });
for (const post of [...spec.posts, ...spec.stories.map((s) => ({ ...s, slides: [s] }))]) {
  if (only.size && !only.has(post.id)) continue;
  const frames = post.slides.map((s, i) => shoot(s, post.slides.length > 1 ? `${post.id}-${i + 1}.png` : `${post.id}.png`));
  if (post.format === "reel") reel(frames, `${post.id}.mp4`);
  console.log(`✓ ${post.id} (${frames.length} slide${frames.length > 1 ? "s" : ""}${post.format === "reel" ? " + mp4" : ""})`);
}
rmSync(tmpDir, { recursive: true, force: true });
