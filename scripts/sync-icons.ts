// Copies apps/<slug>/icon.png to public/app-icons/<slug>.png before `next build`, so icons are
// served as plain static files (no route handler, nothing to prerender).
import fs from "node:fs";
import path from "node:path";

const appsDir = path.join(process.env.REGISTRY_DIR ? path.resolve(process.env.REGISTRY_DIR) : process.cwd(), "apps");
const outDir = path.join(process.cwd(), "public", "app-icons");
fs.rmSync(outDir, { recursive: true, force: true });
fs.mkdirSync(outDir, { recursive: true });

let n = 0;
for (const slug of fs.readdirSync(appsDir)) {
  const icon = path.join(appsDir, slug, "icon.png");
  if (!slug.startsWith("_") && fs.existsSync(icon)) {
    fs.copyFileSync(icon, path.join(outDir, `${slug}.png`));
    n++;
  }
}
console.log(`synced ${n} app icon(s) to public/app-icons`);
