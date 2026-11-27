import { readFile, writeFile } from "node:fs/promises";
import { resolve } from "node:path";

const outputDirectory = resolve(process.argv[2] ?? "export/html5/bin");
const indexPath = resolve(outputDirectory, "index.html");
let html = await readFile(indexPath, "utf8");

const viewport = '<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">';
const styles = `<style id="bumpstik-mobile-shell">
  html, body { background: #000; height: 100%; margin: 0; overflow: hidden; width: 100%; }
  body { height: 100svh; width: 100vw; }
  canvas {
    display: block;
    height: 100svh !important;
    touch-action: none;
    user-select: none;
    -webkit-touch-callout: none;
    -webkit-user-select: none;
    width: 100vw !important;
  }
</style>`;

if (/<meta\b[^>]*\bname=["']viewport["'][^>]*>/i.test(html))
  html = html.replace(/<meta\b[^>]*\bname=["']viewport["'][^>]*>/i, viewport);
else
  html = html.replace(/<head([^>]*)>/i, `<head$1>\n  ${viewport}`);
if (!html.includes('id="bumpstik-mobile-shell"'))
  html = html.replace(/<\/head>/i, `  ${styles}\n</head>`);

await writeFile(indexPath, html);
