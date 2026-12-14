import { readFileSync, existsSync } from "node:fs";
import { resolve, dirname } from "node:path";
import { fileURLToPath } from "node:url";

const root = resolve(dirname(fileURLToPath(import.meta.url)), "..");
const read = (path) => readFileSync(resolve(root, path), "utf8");
const fail = (message) => {
  console.error(`FAIL: ${message}`);
  process.exitCode = 1;
};
const pass = (message) => console.log(`PASS: ${message}`);

const html = read("index.html");
const app = read("app.js");
const manifestText = read("manifest.webmanifest");
const manifest = JSON.parse(manifestText);
const ids = new Set([...html.matchAll(/\bid="([^"]+)"/g)].map((m) => m[1]));

for (const path of ["index.html", "styles.css", "app.js", "sw.js", "manifest.webmanifest", "assets/korax-mark.svg"]) {
  if (existsSync(resolve(root, path))) pass(`required file exists: ${path}`);
  else fail(`missing required file: ${path}`);
}

for (const match of html.matchAll(/(?:src|href)="([^"]+)"/g)) {
  const target = match[1];
  if (/^(?:https?:|#|data:|mailto:|tel:)/i.test(target)) continue;
  const localPath = target.split(/[?#]/, 1)[0];
  if (!existsSync(resolve(root, localPath))) fail(`HTML reference not found: ${target}`);
}
pass("local HTML resource references checked");

const staticSelectors = [...app.matchAll(/\$\(['"]#([A-Za-z0-9_-]+)['"]\)/g)].map((m) => m[1]);
const missingSelectors = [...new Set(staticSelectors)].filter((id) =>
  !ids.has(id) && !["saveTestOrder", "playerId"].includes(id)
);
if (missingSelectors.length) fail(`static JS selectors missing from HTML: ${missingSelectors.join(", ")}`);
else pass("static JavaScript ID selectors resolve to HTML elements");

if (manifest.lang !== "ar" || manifest.dir !== "rtl") fail("PWA manifest must declare Arabic RTL");
else pass("PWA manifest declares Arabic RTL");
if (!manifest.icons?.some((icon) => icon.src === "assets/korax-mark.svg")) fail("PWA icon reference missing");
else pass("PWA icon reference present");

if (!html.includes('dir="rtl"') || !html.includes('lang="ar"')) fail("document must declare Arabic RTL");
else pass("HTML declares Arabic RTL");

if (!app.includes("Local demo data only") && !app.includes("status:'pending'")) {
  fail("expected explicit local/test order handling was not found");
} else {
  pass("local test-order flow marker found");
}

if (app.includes("service_role") || app.includes("sk_live_") || app.includes("SUPPLIER_API_SECRET=")) {
  fail("possible server secret leaked into browser JavaScript");
} else {
  pass("no known server-secret marker in browser JavaScript");
}

if (process.exitCode) process.exit(process.exitCode);
console.log("KORAX static smoke checks completed.");
