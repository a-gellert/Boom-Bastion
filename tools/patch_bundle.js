#!/usr/bin/env node
// tools/patch_bundle.js — post-build web polish.
// Copies the app icon and the Poki SDK bridge into the bundle and injects favicon,
// theme and social meta into Defold's index.html.
//
//   node tools/patch_bundle.js "bundle/web/Bastion Blast"

'use strict';

const fs = require('fs');
const path = require('path');

const ROOT = path.resolve(__dirname, '..');
const APP = process.argv[2];
const RELEASE = process.argv.includes('--release');
if (!APP) {
  console.error('usage: node tools/patch_bundle.js <app_dir> [--release]');
  process.exit(2);
}

const app = path.resolve(APP);
const index = path.join(app, 'index.html');
if (!fs.existsSync(index)) {
  console.error('index.html not found in', app);
  process.exit(1);
}

const ICON = path.join(ROOT, 'main', 'assets', 'icon.png');
const POKI = path.join(ROOT, 'tools', 'web', 'poki.js');
const OFL = path.join(ROOT, 'main', 'assets', 'fonts', 'OFL-Rubik.txt');
if (!fs.existsSync(ICON) || !fs.existsSync(POKI) || !fs.existsSync(OFL)) {
  console.error('missing icon, poki bridge or OFL license');
  process.exit(1);
}
fs.copyFileSync(ICON, path.join(app, 'icon.png'));
fs.copyFileSync(OFL, path.join(app, 'OFL-Rubik.txt'));
let pokiSrc = fs.readFileSync(POKI, 'utf8');
if (RELEASE) {
  pokiSrc = pokiSrc.replace(
    'return window.BastionPokiTest === true;',
    'return false;'
  );
}
fs.writeFileSync(path.join(app, 'poki.js'), pokiSrc);

const MARK = '<!-- bastion-web-meta -->';
const META = `${MARK}
<meta name="theme-color" content="#0b1222">
<meta name="description" content="Bastion Blast - turn-based castle demolition. Pull, release, collapse the enemy keep.">
<meta property="og:title" content="Bastion Blast">
<meta property="og:description" content="Turn-based castle demolition: pull, release, collapse the enemy keep.">
<meta property="og:type" content="website">
<meta property="og:image" content="icon.png">
<link rel="icon" type="image/png" sizes="512x512" href="icon.png">
<link rel="apple-touch-icon" href="icon.png">
<style id="bastion-layout">
html,body{background:#0b1222!important;overflow:hidden!important;overscroll-behavior:none;height:100%;}
body{position:fixed;inset:0;margin:0;}
.canvas-app-container{background:#0b1222!important;}
.canvas-app-canvas-container{position:absolute!important;inset:0!important;width:100%!important;height:100%!important;display:flex!important;align-items:center!important;justify-content:center!important;}
#canvas{max-width:100%;max-height:100%;display:block;margin:auto;touch-action:none;}
.buttons-background{display:none!important;}
#bastion-rotate{display:none;position:fixed;inset:0;z-index:9999;background:#0b1222;color:#ffcd4a;font-family:Arial,Helvetica,sans-serif;flex-direction:column;align-items:center;justify-content:center;text-align:center;gap:14px;padding:24px;}
#bastion-rotate .icon{font-size:76px;line-height:1;transform:rotate(90deg);}
#bastion-rotate .title{font-size:24px;font-weight:800;letter-spacing:1px;}
#bastion-rotate .sub{font-size:13px;color:#c6d4e8;max-width:420px;line-height:1.5;}
@media (orientation:portrait) and (max-width:900px){#bastion-rotate{display:flex;}}
</style>
<script src="poki.js"></script>`;

let html = fs.readFileSync(index, 'utf8');
if (!html.includes(MARK)) {
  if (!html.includes('</head>')) {
    console.error('no </head> in index.html');
    process.exit(1);
  }
  html = html.replace('</head>', `${META}\n</head>`);
}
if (/<title>[^<]*<\/title>/i.test(html)) {
  html = html.replace(/<title>[^<]*<\/title>/i, '<title>Bastion Blast</title>');
} else {
  html = html.replace('</head>', '<title>Bastion Blast</title>\n</head>');
}

const ROTATE_MARK = '<!-- bastion-rotate-overlay -->';
const ROTATE = `${ROTATE_MARK}
<div id="bastion-rotate">
  <div class="icon">&#8635;</div>
  <div class="title">ROTATE YOUR DEVICE</div>
  <div class="sub">LANDSCAPE · ГОРИЗОНТАЛЬНО · PAISAJE · YATAY</div>
</div>`;
if (!html.includes(ROTATE_MARK)) {
  if (!html.includes('</body>')) {
    console.error('no </body> in index.html');
    process.exit(1);
  }
  html = html.replace('</body>', `${ROTATE}\n</body>`);
}
fs.writeFileSync(index, html);

console.log('WEB PATCH OK (icon, OFL, favicon, meta, layout, poki bridge)');
