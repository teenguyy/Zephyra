// ZEPHYRA: rebuild the working (Appwrite) site + APK download, deploy and promote it.
// Run from this folder:   node restore-live-site.mjs
import fs from "node:fs";
import path from "node:path";
import os from "node:os";
import { spawnSync } from "node:child_process";

const TEAM = "team_5V5Oiq1G9MJnom3qDgLeTYkW";
const GOOD = "dpl_6SaUburMAT1f7YyDRWUQqtH5CZGs"; // last working site (feedback OK)
const HERE = process.cwd();
const OUT = path.resolve(HERE, "..", "zephyra-website-live");

function findToken() {
  if (process.env.VERCEL_TOKEN) return process.env.VERCEL_TOKEN;
  const h = os.homedir(), A = process.env.APPDATA || "", L = process.env.LOCALAPPDATA || "";
  const cands = [
    path.join(A, "com.vercel.cli", "Data", "auth.json"),
    path.join(L, "com.vercel.cli", "Data", "auth.json"),
    path.join(A, "com.vercel.cli", "auth.json"),
    path.join(A, "xdg.data", "com.vercel.cli", "auth.json"),
    path.join(h, ".local", "share", "com.vercel.cli", "auth.json"),
    path.join(h, "Library", "Application Support", "com.vercel.cli", "auth.json"),
    path.join(h, ".vercel", "auth.json"),
  ];
  for (const c of cands) {
    try { const t = JSON.parse(fs.readFileSync(c, "utf8")).token; if (t) return t; } catch {}
  }
  return null;
}

const token = findToken();
if (!token) {
  console.error("Couldn't find your Vercel login. Run:  npx vercel login   then run this script again.");
  process.exit(1);
}
const H = { Authorization: `Bearer ${token}` };

async function api(p) {
  const r = await fetch(`https://api.vercel.com${p}${p.includes("?") ? "&" : "?"}teamId=${TEAM}`, { headers: H });
  if (!r.ok) throw new Error(`${r.status} ${p}: ${(await r.text()).slice(0, 200)}`);
  return r;
}
function walk(nodes, p = "") {
  const out = [];
  for (const n of nodes) {
    const q = p + "/" + n.name;
    if (n.type === "directory") out.push(...walk(n.children || [], q));
    else out.push({ q, uid: n.uid });
  }
  return out;
}

console.log("1/4  Downloading the working site's source from Vercel...");
const tree = await (await api(`/v6/deployments/${GOOD}/files`)).json();
const files = walk(tree).filter((f) => f.q.startsWith("/src/"));
fs.mkdirSync(OUT, { recursive: true });
for (const f of files) {
  const rel = f.q.slice(5);
  const r = await api(`/v7/deployments/${GOOD}/files/${f.uid}`);
  const buf = Buffer.from(await r.arrayBuffer());
  let data = buf;
  try { const j = JSON.parse(buf.toString("utf8")); if (j && typeof j.data === "string") data = Buffer.from(j.data, "base64"); } catch {}
  const dest = path.join(OUT, rel);
  fs.mkdirSync(path.dirname(dest), { recursive: true });
  fs.writeFileSync(dest, data);
}
console.log(`     ${files.length} files -> ${OUT}`);

console.log("2/4  Adding the APK download (v0.5.1)...");
fs.copyFileSync(path.join(HERE, "src", "config", "release.ts"), path.join(OUT, "src", "config", "release.ts"));
fs.mkdirSync(path.join(OUT, "public", "downloads"), { recursive: true });
fs.copyFileSync(path.join(HERE, "public", "downloads", "ZEPHYRA-v0.5.1.apk"), path.join(OUT, "public", "downloads", "ZEPHYRA-v0.5.1.apk"));
fs.mkdirSync(path.join(OUT, ".vercel"), { recursive: true });
fs.copyFileSync(path.join(HERE, ".vercel", "project.json"), path.join(OUT, ".vercel", "project.json"));

console.log("3/4  Deploying to Vercel (takes ~1 min)...");
const dep = spawnSync("npx", ["vercel", "deploy", "--prod", "--yes"], { cwd: OUT, shell: true, encoding: "utf8", stdio: ["inherit", "pipe", "inherit"] });
process.stdout.write(dep.stdout || "");
const url = (dep.stdout || "").match(/https:\/\/[a-z0-9-]+\.vercel\.app/i)?.[0];
if (dep.status !== 0 || !url) { console.error("Deploy failed. Copy the output above and send it to Claude."); process.exit(1); }

console.log(`4/4  Making ${url} the live site...`);
spawnSync("npx", ["vercel", "promote", url, "--yes"], { cwd: OUT, shell: true, stdio: "inherit" });

console.log("\nDone. From now on, deploy ONLY from:\n  " + OUT);
