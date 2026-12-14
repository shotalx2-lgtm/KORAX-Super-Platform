import { readFileSync, existsSync } from "node:fs";
import { resolve, dirname } from "node:path";
import { fileURLToPath } from "node:url";
const root=resolve(dirname(fileURLToPath(import.meta.url)),"..");
const read=p=>readFileSync(resolve(root,p),"utf8");
const fail=m=>{console.error("FAIL: "+m);process.exitCode=1};
const pass=m=>console.log("PASS: "+m);
const html=read("egypt/index.html");
const js=read("egypt/app.js");
const manifest=JSON.parse(read("egypt/manifest.webmanifest"));
for(const p of ["egypt/index.html","egypt/app.js","egypt/styles.css","egypt/sw.js","egypt/manifest.webmanifest","egypt/assets/tam-cash.svg"]){if(existsSync(resolve(root,p)))pass("exists "+p);else fail("missing "+p)}
const ids=new Set([...html.matchAll(/\bid="([^"]+)"/g)].map(m=>m[1]));
const selectors=[...js.matchAll(/\$\(['"]#([A-Za-z0-9_-]+)['"]\)/g)].map(m=>m[1]);
const missing=[...new Set(selectors)].filter(id=>!ids.has(id));
if(missing.length)fail("missing JS element IDs: "+missing.join(", "));else pass("JS selectors resolve");
for(const m of html.matchAll(/(?:src|href)="([^"]+)"/g)){const target=m[1];if(/^(https?:|#|data:|mailto:|tel:)/i.test(target))continue;const p=target.split(/[?#]/,1)[0];if(!existsSync(resolve(root,"egypt",p)))fail("missing local asset "+target)}
if(manifest.lang!=="ar"||manifest.dir!=="rtl")fail("manifest must be Arabic RTL");else pass("Arabic RTL manifest");
if(!read("supabase/migrations/20261214240000_flousy_egypt_services_catalog.sql").includes("sale_enabled boolean not null default false"))fail("services must default to non-saleable");else pass("catalogue defaults to non-saleable");
if(js.includes("service_role")||js.includes("SUPABASE_SERVICE_ROLE_KEY")||js.includes("sk_live_"))fail("server secret marker in browser code");else pass("no server-only key in frontend");
if(!js.includes("egypt_services")||!js.includes("support-api"))fail("expected Supabase catalogue/support integration missing");else pass("Supabase catalogue and support clients found");
if(process.exitCode)process.exit(process.exitCode);
if(!html.includes('TAM CASH')||!html.includes('تم كاش'))fail('TAM CASH branding missing');else pass('TAM CASH branding present');
if(!js.includes("register('./sw.js')")||!js.includes('async function loadOrders()'))fail('PWA install or account order history missing');else pass('PWA install and account order history found');
console.log("TAM CASH Egypt smoke checks completed.");