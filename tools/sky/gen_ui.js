#!/usr/bin/env node
// Draws the interface: SVG in a headless browser -> art/ui/ui/*.png, ui.atlas, src/ui/slices.lua
//   node tools/sky/gen_ui.js [--only=part_of_name]
// Coins, chests and medals come from Blender: tools/sky/blender/icons.py -> icons.atlas
const fs = require('fs'), path = require('path'), http = require('http'), os = require('os');
const { spawn, spawnSync } = require('child_process');
const ROOT = path.resolve(__dirname, '..', '..');
const ONLY = (process.argv.find(a => a.startsWith('--only=')) || '').slice(7);
const SPRITES = [];
// the kit was drawn in violet: everything but the violet button and frame is turned to the blue of the sky
const KEEP = new Set(['btn_violet', 'frame3', 'btn_pink']);
const turn = html => html.replace(/#([0-9a-f]{6})\b/gi, (m, h) => {
  let [r, g, b] = [0, 2, 4].map(i => parseInt(h.slice(i, i + 2), 16) / 255);
  const mx = Math.max(r, g, b), mn = Math.min(r, g, b), d = mx - mn, l = (mx + mn) / 2;
  if (d < 0.02) return m;
  let hue = mx === r ? ((g - b) / d + 6) % 6 : mx === g ? (b - r) / d + 2 : (r - g) / d + 4;
  hue *= 60;
  if (hue < 236 || hue > 292) return m;
  const s = d / (1 - Math.abs(2 * l - 1)), H = 212 - (hue - 254) * 0.25, L = Math.min(0.97, l * 1.02 + 0.01), S = Math.min(1, s * 1.02);
  const c = (1 - Math.abs(2 * L - 1)) * S, x = c * (1 - Math.abs((H / 60) % 2 - 1)), q = L - c / 2;
  const [R, G, B] = H < 180 ? [0, c, x] : H < 240 ? [0, x, c] : [x, 0, c];
  return '#' + [R, G, B].map(v => Math.round((v + q) * 255).toString(16).padStart(2, '0')).join('');
});
const add = (name, w, h, html, slice) => SPRITES.push({ dir: 'ui', name, w, h, html: KEEP.has(name) ? html.replace(/#1a0f42/g, '#0f2a4e') : turn(html), slice });
const svg = (w, h, body, vb) => `<svg width="${w}" height="${h}" viewBox="${vb || `0 0 ${w} ${h}`}">${body}</svg>`;
const lg = (id, ...st) => `<linearGradient id="${id}" x1="0" y1="0" x2="0" y2="1">${st.map(([o, c, a]) => `<stop offset="${o}" stop-color="${c}"${a !== undefined ? ` stop-opacity="${a}"` : ''}/>`).join('')}</linearGradient>`;
const rr = (x, y, w, h, r, attr) => `<rect x="${x}" y="${y}" width="${w}" height="${h}" rx="${r}" ${attr}/>`;
const INK = '#1a0f42';

// ------------------------------------------------------------------ panels: carved boards with a light rim
const panel = (w, h, r, top, bot, rim, inner) => svg(w, h, `<defs>${lg('g', [0, top], [1, bot])}</defs>
${rr(0, 0, w, h, r, `fill="${INK}"`)}${rr(4, 4, w - 8, h - 8, r - 4, `fill="${rim}"`)}${rr(4, 9, w - 8, h - 13, r - 4, `fill="${inner}"`)}${rr(9, 10, w - 18, h - 20, r - 9, 'fill="url(#g)"')}`);
add('panel', 128, 128, panel(128, 128, 32, '#6d48e0', '#4526a8', '#b79bff', '#5a35c8'), 42);
add('panel_dark', 128, 128, panel(128, 128, 32, '#35207e', '#26155e', '#6a4cc8', '#3d2690'), 42);
add('panel_light', 128, 128, panel(128, 128, 32, '#fffaf0', '#f0e2ff', '#ffffff', '#cdb8f0'), 42);
add('card', 96, 96, svg(96, 96, `${rr(0, 0, 96, 96, 24, `fill="${INK}" opacity=".9"`)}${rr(3, 3, 90, 90, 21, 'fill="#7f5cf0"')}${rr(6, 6, 84, 84, 18, 'fill="#3a2290"')}`), 30);
add('card_on', 96, 96, svg(96, 96, `<defs>${lg('g', [0, '#ffb52e'], [1, '#f0641c'])}</defs>${rr(0, 0, 96, 96, 24, `fill="${INK}"`)}${rr(3, 3, 90, 90, 21, 'fill="#fff0a8"')}${rr(8, 8, 80, 80, 16, 'fill="url(#g)"')}`), 30);
add('hole', 96, 96, svg(96, 96, `${rr(0, 0, 96, 96, 24, `fill="${INK}" opacity=".55"`)}${rr(4, 7, 88, 86, 20, 'fill="#1f1152" opacity=".75"')}`), 30);
add('dash', 96, 96, svg(96, 96, `${rr(0, 0, 96, 96, 24, `fill="${INK}" opacity=".45"`)}${rr(6, 6, 84, 84, 18, 'fill="none" stroke="#b79bff" stroke-opacity=".55" stroke-width="4" stroke-dasharray="14 10"')}`), 0);
add('plate', 88, 64, svg(88, 64, `${rr(0, 0, 88, 64, 32, `fill="${INK}" opacity=".78"`)}${rr(2.5, 2.5, 83, 59, 29.5, 'fill="none" stroke="#c9b2ff" stroke-opacity=".40" stroke-width="3"')}`), 31);
// frames of the cards of the heroes: hollow, over a portrait
const frame = (a, b, c) => svg(112, 112, `<defs>${lg('g', [0, a], [.5, b], [1, c])}</defs>
<path fill-rule="evenodd" fill="${INK}" d="M26 0H86A26 26 0 0 1 112 26V86A26 26 0 0 1 86 112H26A26 26 0 0 1 0 86V26A26 26 0 0 1 26 0ZM28 15A13 13 0 0 0 15 28V84A13 13 0 0 0 28 97H84A13 13 0 0 0 97 84V28A13 13 0 0 0 84 15Z"/>
<path fill-rule="evenodd" fill="url(#g)" d="M27 4H85A23 23 0 0 1 108 27V85A23 23 0 0 1 85 108H27A23 23 0 0 1 4 85V27A23 23 0 0 1 27 4ZM28 12A16 16 0 0 0 12 28V84A16 16 0 0 0 28 100H84A16 16 0 0 0 100 84V28A16 16 0 0 0 84 12Z"/>
<path d="M27 6.5H85" stroke="#fff" stroke-opacity=".7" stroke-width="3" stroke-linecap="round"/>`);
add('frame1', 112, 112, frame('#d3e0f2', '#8fa8cc', '#5f7aa6'), 32);
add('frame2', 112, 112, frame('#a8ecff', '#2fa8ff', '#1468d8'), 32);
add('frame3', 112, 112, frame('#f0c0ff', '#b45cff', '#7a24d8'), 32);
add('frame4', 112, 112, frame('#fff6b0', '#ffc62a', '#f0801c'), 32);
function button(w, h, r, a, b, side, rim) {
  const d = 12;
  return svg(w, h, `<defs>${lg('g', [0, a], [1, b])}</defs>
${rr(0, 0, w, h, r + 2, `fill="${INK}"`)}${rr(4, 6, w - 8, h - 10, r - 2, `fill="${side}"`)}${rr(4, 4, w - 8, h - 8 - d, r - 2, `fill="${rim}"`)}${rr(8, 8, w - 16, h - 16 - d, r - 6, 'fill="url(#g)"')}
<path d="M${r} ${h * .46}H${w - r}" stroke="#fff" stroke-opacity=".0"/>${rr(14, 12, w - 28, 9, 4.5, 'fill="#fff" opacity=".42"')}`);
}
const BT = { main: ['#ffd23a', '#ff8a1a', '#b34a0a', '#fff2b0'], blue: ['#66c8ff', '#2a7cf0', '#16489c', '#cdefff'], green: ['#a8f04e', '#3cb82e', '#1c7022', '#eaffb8'], violet: ['#a678ff', '#6a3ae8', '#3c1a98', '#dcc8ff'], red: ['#ff8272', '#e2303e', '#8c1626', '#ffd2ca'], pink: ['#ff96d0', '#ee3a90', '#98195a', '#ffdaee'], off: ['#a9a3c4', '#7c769e', '#4a4470', '#cfcae4'] };
for (const k in BT) add('btn_' + k, 128, 112, button(128, 112, 30, ...BT[k]), 44);
add('tab', 104, 80, svg(104, 80, `${rr(0, 0, 104, 80, 24, `fill="${INK}"`)}${rr(4, 4, 96, 72, 20, 'fill="#5533c0"')}${rr(8, 7, 88, 8, 4, 'fill="#fff" opacity=".18"')}`), 32);
add('tab_on', 104, 80, svg(104, 80, `<defs>${lg('g', [0, '#fff3a8'], [1, '#ffbe2a'])}</defs>${rr(0, 0, 104, 80, 24, `fill="${INK}"`)}${rr(4, 4, 96, 72, 20, 'fill="#fff"')}${rr(8, 8, 88, 64, 16, 'fill="url(#g)"')}`), 32);
add('nav', 64, 128, svg(64, 128, `<defs>${lg('g', [0, '#4a2cb0'], [1, '#2a1670'])}</defs><rect width="64" height="128" fill="${INK}"/><rect y="4" width="64" height="124" fill="#9a7cf5"/><rect y="9" width="64" height="119" fill="url(#g)"/>`));
add('nav_on', 128, 128, svg(128, 128, `<defs>${lg('g', [0, '#8f68ff'], [1, '#5a34d0'])}</defs><rect width="128" height="128" fill="url(#g)"/><rect width="128" height="7" fill="#e2d2ff"/><rect width="4" height="128" fill="${INK}" opacity=".5"/><rect x="124" width="4" height="128" fill="${INK}" opacity=".5"/>`), 20);
// ------------------------------------------------------------------ bars, light, simple shapes (white ones are coloured by the game)
add('bar_bg', 56, 36, svg(56, 36, `${rr(0, 0, 56, 36, 14, `fill="${INK}"`)}${rr(3, 3, 50, 30, 11, 'fill="#2a1a66"')}`), 14);
add('bar', 48, 28, svg(48, 28, `<defs>${lg('g', [0, '#ffffff'], [.46, '#f4f4f4'], [.5, '#d6d6d6'], [1, '#c2c2c2'])}</defs>${rr(0, 0, 48, 28, 10, 'fill="url(#g)"')}`), 10);
add('white', 16, 16, `<div style="width:16px;height:16px;background:#fff"></div>`, 4);
add('round', 64, 64, svg(64, 64, '<circle cx="32" cy="32" r="31" fill="#fff"/>'));
add('soft', 80, 80, svg(80, 80, rr(0, 0, 80, 80, 24, 'fill="#fff"')), 26);
add('ring', 160, 160, svg(160, 160, '<circle cx="80" cy="80" r="70" fill="none" stroke="#fff" stroke-width="15"/>'));
add('glow', 128, 128, `<div style="width:128px;height:128px;background:radial-gradient(circle,rgba(255,255,255,.95),rgba(255,255,255,.35) 35%,rgba(255,255,255,0) 70%)"></div>`);
add('fade_b', 16, 128, `<div style="width:16px;height:128px;background:linear-gradient(0deg,#fff,rgba(255,255,255,0))"></div>`);
add('fade_l', 128, 16, `<div style="width:128px;height:16px;background:linear-gradient(90deg,#fff,rgba(255,255,255,0))"></div>`);
add('shine', 96, 128, svg(96, 128, `<defs><linearGradient id="g"><stop offset="0" stop-color="#fff" stop-opacity="0"/><stop offset=".5" stop-color="#fff" stop-opacity=".85"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></linearGradient></defs><path d="M44 0H96L52 128H0Z" fill="url(#g)"/>`));
add('rays', 384, 384, svg(384, 384, `<defs><radialGradient id="r" gradientUnits="userSpaceOnUse" cx="192" cy="192" r="192"><stop offset="0" stop-color="#fff" stop-opacity=".95"/><stop offset="1" stop-color="#fff" stop-opacity="0"/></radialGradient></defs><path fill="url(#r)" d="${Array.from({ length: 12 }, (_, i) => { const a = i * Math.PI / 6, b = a + .26, p = q => `${192 + 192 * Math.cos(q)} ${192 + 192 * Math.sin(q)}`; return `M192 192L${p(a)}L${p(b)}Z`; }).join('')}"/>`));
add('vign', 256, 256, `<div style="width:256px;height:256px;background:radial-gradient(ellipse at center,rgba(255,255,255,0) 52%,rgba(255,255,255,.95) 100%)"></div>`);
const ribbon = (a, b, c) => svg(360, 104, `<defs>${lg('g', [0, a], [1, b])}</defs><path d="M4 28H70V100H4L28 64Z" fill="${c}" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/><path d="M356 28H290V100H356L332 64Z" fill="${c}" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/><path d="M38 6H322V82H38Z" fill="url(#g)" stroke="${INK}" stroke-width="6" stroke-linejoin="round"/><path d="M44 13H316" stroke="#fff" stroke-opacity=".55" stroke-width="5"/>`);
add('ribbon', 360, 104, ribbon('#ffc62e', '#ff861c', '#b84a0c'));
add('ribbon_blue', 360, 104, ribbon('#7a9cff', '#4a4ae0', '#2a2a98'));
add('level', 72, 76, svg(72, 76, `<defs>${lg('g', [0, '#8a66ff'], [1, '#4c28c8'])}</defs><path d="M36 2L68 16V46C68 60 52 70 36 74C20 70 4 60 4 46V16Z" fill="${INK}"/><path d="M36 7L63 19V45C63 56 50 65 36 69C22 65 9 56 9 45V19Z" fill="#fff"/><path d="M36 13L58 23V45C58 53 47 60 36 63C25 60 14 53 14 45V23Z" fill="url(#g)"/>`));
add('level_foe', 72, 76, svg(72, 76, `<defs>${lg('g', [0, '#ff7a6a'], [1, '#c81e3a'])}</defs><path d="M36 2L68 16V46C68 60 52 70 36 74C20 70 4 60 4 46V16Z" fill="${INK}"/><path d="M36 7L63 19V45C63 56 50 65 36 69C22 65 9 56 9 45V19Z" fill="#fff"/><path d="M36 13L58 23V45C58 53 47 60 36 63C25 60 14 53 14 45V23Z" fill="url(#g)"/>`));
add('bubble', 128, 112, svg(128, 112, `${rr(0, 0, 128, 112, 32, `fill="${INK}"`)}${rr(5, 5, 118, 102, 27, 'fill="#fff"')}`), 44);
add('bubble_tip', 56, 40, svg(56, 40, `<path d="M4 0L28 38L52 0Z" fill="${INK}"/><path d="M11 0L28 27L45 0Z" fill="#fff"/>`));
add('pip', 40, 40, svg(40, 40, `<circle cx="20" cy="20" r="19" fill="${INK}"/><circle cx="20" cy="20" r="14" fill="#fff"/>`));
// ------------------------------------------------------------------ the SMASH button
const BALLS = `<circle cx="66" cy="104" r="21"/><circle cx="124" cy="104" r="21"/><circle cx="95" cy="66" r="23"/>`;
const smash = (a, b, rim) => svg(190, 190, `<defs>${lg('g', [0, a], [1, b])}</defs><circle cx="95" cy="98" r="92" fill="${INK}"/><circle cx="95" cy="95" r="88" fill="${rim}"/><circle cx="95" cy="95" r="76" fill="${INK}"/><circle cx="95" cy="95" r="71" fill="url(#g)"/><ellipse cx="95" cy="50" rx="46" ry="17" fill="#fff" opacity=".28"/>
<g transform="translate(0 6)"><g fill="${INK}" stroke="${INK}" stroke-width="14">${BALLS}</g><g fill="#fff">${BALLS}</g><g fill="${INK}" opacity=".16"><circle cx="72" cy="110" r="14"/><circle cx="130" cy="110" r="14"/><circle cx="101" cy="73" r="15"/></g><path d="M95 40V26M95 26L104 18" stroke="#fff" stroke-width="6" stroke-linecap="round" fill="none"/></g>`);
add('smash_off', 190, 190, smash('#8a94ac', '#545f80', '#bcc6dc'));
add('smash_on', 190, 190, smash('#ff9a2a', '#f0381c', '#ffe27a'));
// ------------------------------------------------------------------ simple signs: white with a dark edge
const sign = (name, body) => add('s_' + name, 96, 96, svg(96, 96, `<g stroke="${INK}" stroke-width="15" stroke-linejoin="round" stroke-linecap="round" fill="${INK}">${body}</g><g stroke="#fff" stroke-width="0" stroke-linejoin="round" stroke-linecap="round" fill="#fff">${body}</g>`));
const line = (name, d, w = 11) => add('s_' + name, 96, 96, svg(96, 96, `<g fill="none" stroke-linejoin="round" stroke-linecap="round"><path d="${d}" stroke="${INK}" stroke-width="${w + 12}"/><path d="${d}" stroke="#fff" stroke-width="${w}"/></g>`));
const gear = Array.from({ length: 16 }, (_, i) => { const a = (i - .5) * Math.PI / 8, r = i % 2 ? 26 : 37; return [a + .08, a + Math.PI / 8 - .08].map(q => `${48 + r * Math.cos(q)} ${48 + r * Math.sin(q)}`).join('L'); }).join('L');
add('s_gear', 96, 96, svg(96, 96, `<path d="M${gear}Z" fill="#fff" stroke="${INK}" stroke-width="7" stroke-linejoin="round" paint-order="stroke"/><circle cx="48" cy="48" r="12" fill="${INK}"/>`));
sign('play', '<path d="M30 18L78 48L30 78Z"/>');
sign('pause', '<path d="M26 20H40V76H26ZM56 20H70V76H56Z"/>');
line('back', 'M58 20L30 48L58 76');
line('next', 'M38 20L66 48L38 76');
line('close', 'M26 26L70 70M70 26L26 70');
line('check', 'M20 50L40 70L76 28');
line('plus', 'M48 22V74M22 48H74');
line('fast', 'M22 24L46 48L22 72M50 24L74 48L50 72', 10);
line('retry', 'M72 34A30 30 0 1 0 78 54M74 16V36H54', 10);
sign('home', '<path d="M48 14L86 48H74V80H56V58H40V80H22V48H10Z"/>');
sign('lock', '<path d="M22 44H74V82H22Z"/><path d="M32 44V32A16 16 0 0 1 64 32V44H54V33A6 6 0 0 0 42 33V44Z"/>');
sign('cart', '<path d="M10 18H24L28 30H86L76 60H34L22 26H10Z"/><circle cx="40" cy="74" r="8"/><circle cx="68" cy="74" r="8"/>');
sign('list', '<path d="M34 20H84V32H34ZM34 42H84V54H34ZM34 64H84V76H34ZM12 20H24V32H12ZM12 42H24V54H12ZM12 64H24V76H12Z"/>');
add('s_clock', 96, 96, svg(96, 96, `<circle cx="48" cy="48" r="36" fill="#fff" stroke="${INK}" stroke-width="7"/><path d="M48 28V50L62 60" fill="none" stroke="${INK}" stroke-width="8" stroke-linecap="round" stroke-linejoin="round"/>`));
add('s_info', 96, 96, svg(96, 96, `<circle cx="48" cy="48" r="36" fill="#fff" stroke="${INK}" stroke-width="7"/><path d="M48 46V68" stroke="${INK}" stroke-width="10" stroke-linecap="round"/><circle cx="48" cy="29" r="6.5" fill="${INK}"/>`));
add('s_video', 96, 96, svg(96, 96, `${rr(8, 18, 80, 60, 16, `fill="#fff" stroke="${INK}" stroke-width="7"`)}<path d="M39 33L64 48L39 63Z" fill="${INK}" stroke="${INK}" stroke-width="5" stroke-linejoin="round"/>`));
sign('up', '<path d="M48 14L82 50H62V82H34V50H14Z"/>');
sign('sound', '<path d="M14 36H30L52 18V78L30 60H14Z"/>');
sign('music', '<path d="M34 18L78 10V62A11 11 0 1 1 68 52V30L44 34V72A11 11 0 1 1 34 62Z"/>');
sign('person', '<circle cx="48" cy="30" r="17"/><path d="M16 84C16 62 30 54 48 54S80 62 80 84Z"/>');
sign('two', '<circle cx="32" cy="34" r="14"/><path d="M8 80C8 60 18 52 32 52S56 60 56 80Z"/><circle cx="66" cy="28" r="12"/><path d="M52 46C74 42 88 54 88 74H64C64 62 60 52 52 46Z"/>');
sign('cup', '<path d="M26 12H70V20H86C86 40 78 50 66 52C62 60 56 62 54 64V74H66V84H30V74H42V64C40 62 34 60 30 52C18 50 10 40 10 20H26Z"/>');
sign('sword', '<path d="M82 12L84 14L80 34L46 62L34 50L62 16ZM24 44L52 72L46 78L38 72L24 84L12 72L24 58L18 50Z"/>');
sign('heart', '<path d="M48 82C20 62 10 48 10 33C10 20 20 12 30 12C38 12 45 17 48 24C51 17 58 12 66 12C76 12 86 20 86 33C86 48 76 62 48 82Z"/>');
sign('shield', '<path d="M48 10L82 22V46C82 66 68 80 48 88C28 80 14 66 14 46V22Z"/>');
sign('bolt', '<path d="M56 8L22 54H44L38 88L74 40H52Z"/>');
sign('star', '<path d="M48 8L60 34L88 38L67 57L73 86L48 71L23 86L29 57L8 38L36 34Z"/>');
sign('robot', '<path fill-rule="evenodd" d="M44 8H52V22H72A8 8 0 0 1 80 30V70A8 8 0 0 1 72 78H24A8 8 0 0 1 16 70V30A8 8 0 0 1 24 22H44ZM34 38V54H42V38ZM54 38V54H62V38ZM34 62V68H62V62Z"/><path d="M6 40H12V60H6ZM84 40H90V60H84Z"/>');
sign('wind', '<path d="M10 36H54C62 36 62 24 54 24C50 24 48 27 48 30H38C38 20 46 14 55 14C76 14 76 46 55 46H10ZM10 54H68C88 54 88 84 68 84C59 84 52 78 52 69H62C62 72 65 74 68 74C75 74 75 64 68 64H10Z"/>');
sign('share', '<path d="M56 14L88 42L56 70V54C36 54 22 60 10 78C12 50 28 34 56 30Z"/>');
sign('world', '<path fill-rule="evenodd" d="M48 10A38 38 0 1 0 48 86A38 38 0 1 0 48 10ZM44 20V44H30C31 33 36 24 44 20ZM52 20C60 24 65 33 66 44H52ZM20 52H22C23 60 26 67 30 72C24 67 21 60 20 52ZM30 52H44V76C36 72 31 63 30 52ZM52 52H66C65 63 60 72 52 76ZM20 44C21 36 25 29 30 24C26 30 23 36 22 44ZM76 44H74C73 36 70 30 66 24C71 29 75 36 76 44ZM74 52H76C75 60 71 67 66 72C70 67 73 60 74 52Z"/>');
sign('shake', '<path d="M34 14H62A6 6 0 0 1 68 20V76A6 6 0 0 1 62 82H34A6 6 0 0 1 28 76V20A6 6 0 0 1 34 14Z"/><path d="M14 32L20 40L14 48L20 56L14 64L6 58L10 48L6 38ZM82 32L76 40L82 48L76 56L82 64L90 58L86 48L90 38Z"/>');
sign('drag', '<path d="M48 8L62 26H53V43H70V34L88 48L70 62V53H53V70H62L48 88L34 70H43V53H26V62L8 48L26 34V43H43V26H34Z"/>');
sign('brush', '<path d="M76 10L86 20L52 60L38 46ZM34 50L48 64C46 80 30 86 12 84C22 78 18 58 34 50Z"/>');
sign('noads', '<path fill-rule="evenodd" d="M48 8A40 40 0 1 0 48 88A40 40 0 1 0 48 8ZM48 20A28 28 0 0 1 64 25L25 64A28 28 0 0 1 48 20ZM71 32A28 28 0 0 1 32 71Z"/>');
sign('hammer', '<path d="M18 26L40 10L72 26L64 40L54 36L42 50L32 40L38 30L26 38ZM36 48L48 58L26 84L12 72Z"/>');
sign('undo', '<path d="M40 14V32C70 32 84 46 84 66C84 74 82 80 78 86C76 66 62 56 40 56V74L10 44Z"/>');
sign('trash', '<path d="M34 12H62V20H84V32H12V20H34ZM18 38H78L72 86H24Z"/>');
sign('wand', '<path d="M14 72L56 30L68 42L26 84ZM62 24L72 34L84 22L74 12ZM24 12L28 24L40 28L28 32L24 44L20 32L8 28L20 24ZM78 52L81 61L90 64L81 67L78 76L75 67L66 64L75 61Z"/>');
sign('weight', '<path fill-rule="evenodd" d="M48 8A15 15 0 0 1 61 31H72L86 84H10L24 31H35A15 15 0 0 1 48 8ZM48 17A7 7 0 1 0 48 31A7 7 0 1 0 48 17Z"/>');
sign('map', '<path d="M10 22L34 12L62 22L86 12V74L62 84L34 74L10 84Z"/>');
sign('anchor', '<path fill-rule="evenodd" d="M48 6A13 13 0 0 1 54 31V38H70V50H54V74C64 72 72 66 74 56L64 58L80 40L90 60L84 58C82 76 68 88 48 88S14 76 12 58L6 60L16 40L32 58L22 56C24 66 32 72 42 74V50H26V38H42V31A13 13 0 0 1 48 6ZM48 13A6 6 0 1 0 48 25A6 6 0 1 0 48 13Z"/>');
sign('ice', '<path d="M43 6H53V22L62 15L68 23L53 34V40L58 43L74 34L72 17L82 16L83 28L95 36L90 44L78 38L66 46V50L78 58L90 52L95 60L83 68L82 80L72 79L74 62L58 53L53 56V62L68 73L62 81L53 74V90H43V74L34 81L28 73L43 62V56L38 53L22 62L24 79L14 80L13 68L1 60L6 52L18 58L30 50V46L18 38L6 44L1 36L13 28L14 16L24 17L22 34L38 43L43 40V34L28 23L34 15L43 22Z"/>');
sign('fire', '<path d="M50 6C54 24 78 34 78 60C78 78 64 90 48 90S18 78 18 60C18 46 26 38 32 28C34 36 38 40 42 42C40 28 42 16 50 6Z"/>');
sign('sleep', '<path d="M14 40H46V50L28 70H46V80H12V70L30 50H14ZM54 12H86V22L68 42H86V52H52V42L70 22H54Z"/>');
// roles
sign('T', '<path fill-rule="evenodd" d="M48 8L84 20V46C84 66 70 80 48 90C26 80 12 66 12 46V20ZM43 26V42H28V52H43V72H53V52H68V42H53V26Z"/>');
sign('F', '<path d="M82 12L84 14L80 34L46 62L34 50L62 16ZM24 44L52 72L46 78L38 72L24 84L12 72L24 58L18 50Z"/>');
sign('S', '<path fill-rule="evenodd" d="M43 6H53V16A33 33 0 0 1 80 43H90V53H80A33 33 0 0 1 53 80V90H43V80A33 33 0 0 1 16 53H6V43H16A33 33 0 0 1 43 16ZM48 26A22 22 0 1 0 48 70A22 22 0 1 0 48 26ZM48 38A10 10 0 1 1 48 58A10 10 0 1 1 48 38Z"/>');
sign('H', '<path d="M36 12H60V36H84V60H60V84H36V60H12V36H36Z"/>');
sign('C', '<path d="M43 6H53V22L62 15L68 23L53 34V40L58 43L74 34L72 17L82 16L83 28L95 36L90 44L78 38L66 46V50L78 58L90 52L95 60L83 68L82 80L72 79L74 62L58 53L53 56V62L68 73L62 81L53 74V90H43V74L34 81L28 73L43 62V56L38 53L22 62L24 79L14 80L13 68L1 60L6 52L18 58L30 50V46L18 38L6 44L1 36L13 28L14 16L24 17L22 34L38 43L43 40V34L28 23L34 15L43 22Z"/>');
sign('R', '<path fill-rule="evenodd" d="M10 24C22 16 34 22 48 22S74 16 86 24C90 56 76 76 60 76C52 76 52 66 48 66S44 76 36 76C20 76 6 56 10 24ZM22 40C24 50 38 52 42 46C38 38 28 36 22 40ZM74 40C68 36 58 38 54 46C58 52 72 50 74 40Z"/>');
add('hand', 128, 150, svg(128, 150, `<path d="M44 12C52 4 64 8 64 20V62L70 60C80 57 86 60 88 66C98 64 104 68 105 75C114 75 119 80 119 90C119 122 106 144 78 144C54 144 44 132 34 114L14 84C8 74 20 64 29 72L40 84V20Z" fill="#fff" stroke="${INK}" stroke-width="9" stroke-linejoin="round"/><path d="M66 66V84M87 70V86M104 78V90" stroke="${INK}" stroke-width="6" stroke-linecap="round" fill="none"/>`));
add('chevron', 64, 64, svg(64, 64, `<path d="M8 10L36 32L8 54V40L20 32L8 24ZM30 10L58 32L30 54V40L42 32L30 24Z" fill="#fff"/>`));
// ------------------------------------------------------------------ the name of the game
const t = (x, y, fs, w, s, extra) => `<text x="${x}" y="${y}" font-size="${fs}" textLength="${w}" lengthAdjust="spacingAndGlyphs" ${extra || ''}>${s}</text>`;
const word = () => t(400, 172, 196, 520, 'BOOM') + t(400, 318, 150, 690, 'BASTION');
add('logo', 800, 370, `<div style="width:800px;height:370px">${svg(800, 370, `<defs>${lg('y', [0, '#fffbc8'], [.42, '#ffd52e'], [.55, '#ffab1c'], [1, '#ff6a14'])}${lg('c', [0, '#ffffff'], [.5, '#a8e4ff'], [1, '#2f9af0'])}</defs>
<g font-family="Rubik" font-weight="900" text-anchor="middle" stroke-linejoin="round"><g transform="rotate(-3 400 185)">
<g stroke="#0f2a4e" stroke-width="52" fill="#0f2a4e" transform="translate(0 8)">${word()}</g><g stroke="#ffffff" stroke-width="24" fill="#fff">${word()}</g>
${t(400, 172, 196, 520, 'BOOM', 'fill="url(#y)" stroke="#b8380c" stroke-width="10" paint-order="stroke"')}${t(400, 318, 150, 690, 'BASTION', 'fill="url(#c)" stroke="#14509c" stroke-width="10" paint-order="stroke"')}</g></g>`)}</div>`);

// ------------------------------------------------------------------ the browser
const BROWSER = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find(p => fs.existsSync(p));
const LOCK = path.join(os.tmpdir(), 'scrap_pit_smoke.lock');
for (let t0 = Date.now(); ;) {
  try { fs.writeFileSync(LOCK, String(process.pid), { flag: 'wx' }); break; } catch {}
  let alive = false; try { process.kill(Number(fs.readFileSync(LOCK, 'utf8')), 0); alive = true; } catch {}
  if (!alive) { try { fs.unlinkSync(LOCK); } catch {} continue; }
  if (Date.now() - t0 > 300000) { console.error('the browser is busy'); process.exit(1); }
  Atomics.wait(new Int32Array(new SharedArrayBuffer(4)), 0, 0, 400);
}
process.on('exit', () => { try { if (fs.readFileSync(LOCK, 'utf8') === String(process.pid)) fs.unlinkSync(LOCK); } catch {} });
(async () => {
  const port = 9800 + Math.floor(Math.random() * 100), prof = fs.mkdtempSync(path.join(os.tmpdir(), 'boom_ui_'));
  const proc = spawn(BROWSER, ['--headless=new', '--disable-gpu', `--remote-debugging-port=${port}`, `--user-data-dir=${prof}`, '--window-size=900,700', '--no-first-run', 'about:blank'], { stdio: 'ignore' });
  const sleep = ms => new Promise(r => setTimeout(r, ms));
  let page; for (let i = 0; i < 60 && !page; i++) { await sleep(200); try { page = (await (await fetch(`http://127.0.0.1:${port}/json`)).json()).find(t => t.type === 'page'); } catch {} }
  const ws = new WebSocket(page.webSocketDebuggerUrl); await new Promise(r => ws.onopen = r);
  let id = 0; const wait = new Map();
  ws.onmessage = m => { const d = JSON.parse(m.data); if (wait.has(d.id)) { wait.get(d.id)(d.result); wait.delete(d.id); } };
  const cdp = (method, params = {}) => new Promise(r => { wait.set(++id, r); ws.send(JSON.stringify({ id, method, params })); });
  await cdp('Page.enable'); await cdp('Emulation.setDefaultBackgroundColorOverride', { color: { r: 0, g: 0, b: 0, a: 0 } });
  const font = fs.readFileSync(path.join(__dirname, 'ui_src', 'Rubik-Black.ttf')).toString('base64');
  const frame = (await cdp('Page.getFrameTree')).frameTree.frame.id;
  const css = `<style>@font-face{font-family:Rubik;src:url(data:font/ttf;base64,${font})}*{margin:0;padding:0}body{background:transparent;overflow:hidden}svg{display:block}</style>`;
  await cdp('Page.setDocumentContent', { frameId: frame, html: css + '<div style="font-family:Rubik">.</div><div id="x"></div>' });
  await cdp('Runtime.evaluate', { expression: 'document.fonts.load("20px Rubik").then(()=>1)', awaitPromise: true });
  let n = 0;
  for (const s of SPRITES) {
    if (ONLY && !s.name.includes(ONLY)) continue;
    await cdp('Runtime.evaluate', { expression: `document.body.innerHTML=${JSON.stringify(s.html)}` });
    const r = await cdp('Page.captureScreenshot', { format: 'png', clip: { x: 0, y: 0, width: s.w, height: s.h, scale: 1 } });
    fs.mkdirSync(path.join(ROOT, 'art', 'ui', s.dir), { recursive: true });
    fs.writeFileSync(path.join(ROOT, 'art', 'ui', s.dir, s.name + '.png'), Buffer.from(r.data, 'base64')); n++;
  }
  ws.close(); spawnSync('taskkill', ['/pid', String(proc.pid), '/T', '/F'], { stdio: 'ignore' });
  await sleep(300); try { fs.rmSync(prof, { recursive: true, force: true }); } catch {}
  const atlas = (name, files) => fs.writeFileSync(path.join(ROOT, 'art', 'ui', name + '.atlas'), files.map(f => `images {\n  image: "/art/ui/${f}"\n}\n`).join('') + 'margin: 0\nextrude_borders: 2\ninner_padding: 1\n');
  atlas('ui', SPRITES.map(s => `ui/${s.name}.png`));
  const ic = path.join(ROOT, 'art', 'ui', 'icons');
  if (fs.existsSync(ic)) atlas('icons', fs.readdirSync(ic).filter(f => f.endsWith('.png')).map(f => 'icons/' + f));
  const sl = SPRITES.filter(s => s.slice).map(s => `\t${s.name} = ${s.slice},`).join('\n');
  fs.writeFileSync(path.join(ROOT, 'src', 'ui', 'slices.lua'), `-- created by tools/gen_ui.js: borders of the pictures that stretch\nreturn {\n${sl}\n}\n`);
  console.log(`${n} pictures`); process.exit(0);
})();
