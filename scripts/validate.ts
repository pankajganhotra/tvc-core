// Validates shared/shared.json and every apps/<slug>/ against the schema. Run by CI and `tvc check`.
import fs from "node:fs";
import path from "node:path";
import { getApps, getKpis, getReleases, getShared, readiness, thirdPartiesFor } from "../src/lib/registry";

let failed = false;
const fail = (msg: string) => {
  failed = true;
  console.error(`✗ ${msg}`);
};

try {
  getShared();
  const apps = getApps();
  const packages = new Map<string, string>();
  for (const app of apps) {
    const prev = packages.get(app.packageName);
    if (prev) fail(`${app.slug}: packageName ${app.packageName} already used by ${prev}`);
    packages.set(app.packageName, app.slug);
    try {
      thirdPartiesFor(app);
      getKpis(app.slug);
      getReleases(app.slug);
    } catch (e) {
      fail((e as Error).message);
    }
    for (const f of ["title.txt", "short.txt", "full.txt"]) {
      const file = path.join(process.env.REGISTRY_DIR ?? ".", "apps", app.slug, "listing", "en-US", f);
      if (!fs.existsSync(file)) continue;
      const len = fs.readFileSync(file, "utf8").trim().length;
      const max = { "title.txt": 30, "short.txt": 80, "full.txt": 4000 }[f]!;
      if (len > max) fail(`${file}: ${len} chars (max ${max})`);
    }
    const todo = readiness(app).filter((r) => !r.ok).map((r) => r.label);
    console.log(`${todo.length ? "•" : "✓"} ${app.slug} (${app.status})${todo.length ? ` — todo: ${todo.join("; ")}` : ""}`);
  }
  console.log(`${apps.length} app(s) checked`);
} catch (e) {
  fail((e as Error).message);
}
process.exit(failed ? 1 : 0);
