import { readFile, writeFile } from "node:fs/promises";
import { resolve } from "node:path";

const outputDirectory = resolve(process.argv[2] ?? "export/html5/bin");
const indexPath = resolve(outputDirectory, "index.html");
let html = await readFile(indexPath, "utf8");

const viewport = '<meta name="viewport" content="width=device-width, initial-scale=1, viewport-fit=cover">';
const styles = `<style id="bumpstik-mobile-shell">
  html, body { background: #000; height: 100%; margin: 0; overflow: hidden; }
  body { align-items: center; display: flex; justify-content: center; }
  canvas {
    display: block;
    height: min(100vh, calc(100vw / 1.5));
    max-height: 100%;
    max-width: 100%;
    touch-action: none;
    user-select: none;
    -webkit-touch-callout: none;
    -webkit-user-select: none;
    width: min(100vw, calc(100vh * 1.5));
  }
</style>`;

if (!html.includes('name="viewport"'))
  html = html.replace(/<head([^>]*)>/i, `<head$1>\n  ${viewport}`);
if (!html.includes('id="bumpstik-mobile-shell"'))
  html = html.replace(/<\/head>/i, `  ${styles}\n</head>`);

await writeFile(indexPath, html);
