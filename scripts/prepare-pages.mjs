import { copyFile, readFile, writeFile } from "node:fs/promises";
import { resolve } from "node:path";
import { createHash } from "node:crypto";

const outputDirectory = resolve(process.argv[2] ?? "export/html5/bin");
const indexPath = resolve(outputDirectory, "index.html");
let html = await readFile(indexPath, "utf8");

const viewport = '<meta id="viewport" name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">';
const styles = `<style id="bumpstik-mobile-shell">
  html, body { background: #000; height: 100%; margin: 0; overflow: hidden; width: 100%; }
  body { height: 100svh; width: 100vw; }
  canvas {
    display: block;
    touch-action: none;
    user-select: none;
    -webkit-touch-callout: none;
    -webkit-user-select: none;
  }
</style>`;

if (/<meta\b[^>]*\bname=["']viewport["'][^>]*>/i.test(html))
  html = html.replace(/<meta\b[^>]*\bname=["']viewport["'][^>]*>/i, viewport);
else
  html = html.replace(/<head([^>]*)>/i, `<head$1>\n  ${viewport}`);
if (!html.includes('id="bumpstik-mobile-shell"'))
  html = html.replace(/<\/head>/i, `  ${styles}\n</head>`);

// Use the actual viewport as the initial stage size. CSS stretching a 720x480
// stage leaves the game coordinates and touch coordinates out of agreement.
html = html.replace(/lime\.embed\s*\("BumpStikAP", "openfl-content", 720, 480,/, 'lime.embed ("BumpStikAP", "openfl-content", window.innerWidth, window.innerHeight,');
html = html.replace(/if \(typeof window\.devicePixelRatio[\s\S]*?meta\.setAttribute[\s\S]*?\n\s*\}/, '');
// A new HTML page must not reuse an older cached game bundle.
const bundleHash = createHash("sha256").update(await readFile(resolve(outputDirectory, "BumpStikAP.js"))).digest("hex").slice(0, 12);
html = html.replace(/src="\.\/BumpStikAP\.js(?:\?[^"]*)?"/, `src="./BumpStikAP.js?v=${bundleHash}"`);
const activityScript = await readFile(new URL("../web/ap-activity.js", import.meta.url));
const activityHash = createHash("sha256").update(activityScript).digest("hex").slice(0, 12);
html = html.replace('</body>', `<script src="./ap-activity.js?v=${activityHash}"></script>\n</body>`);
await writeFile(resolve(outputDirectory, "ap-activity.js"), activityScript);
await writeFile(indexPath, html);
await copyFile(new URL("../web/connection-check.html", import.meta.url), resolve(outputDirectory, "connection-check.html"));
