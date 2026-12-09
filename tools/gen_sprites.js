#!/usr/bin/env node
// tools/gen_sprites.js
// Procedural art pack for Bastion Blast: flat cartoon shapes, thick dark outlines,
// blue/red teams, gold gates. No dependencies (zlib is built in).
//
//   node tools/gen_sprites.js
//
// Writes PNGs to main/assets/art, regenerates main/assets/game.atlas and a contact
// sheet at captures/art_sheet.png.

'use strict';

const fs = require('fs');
const path = require('path');
const zlib = require('zlib');

const ROOT = path.resolve(__dirname, '..');
const ART = path.join(ROOT, 'main', 'assets', 'art');
const ATLAS = path.join(ROOT, 'main', 'assets', 'game.atlas');
const SHEET = path.join(ROOT, 'captures', 'art_sheet.png');

// ---------------------------------------------------------------- PNG writer
const CRC_TABLE = (() => {
  const t = new Int32Array(256);
  for (let n = 0; n < 256; n++) {
    let c = n;
    for (let k = 0; k < 8; k++) c = (c & 1) ? (0xedb88320 ^ (c >>> 1)) : (c >>> 1);
    t[n] = c;
  }
  return t;
})();

function crc32(buf) {
  let c = -1;
  for (let i = 0; i < buf.length; i++) c = CRC_TABLE[(c ^ buf[i]) & 0xff] ^ (c >>> 8);
  return (c ^ -1) >>> 0;
}

function pngChunk(type, data) {
  const len = Buffer.alloc(4);
  len.writeUInt32BE(data.length, 0);
  const t = Buffer.from(type, 'ascii');
  const crc = Buffer.alloc(4);
  crc.writeUInt32BE(crc32(Buffer.concat([t, data])), 0);
  return Buffer.concat([len, t, data, crc]);
}

function savePNG(file, w, h, rgba) {
  const sig = Buffer.from([137, 80, 78, 71, 13, 10, 26, 10]);
  const ihdr = Buffer.alloc(13);
  ihdr.writeUInt32BE(w, 0);
  ihdr.writeUInt32BE(h, 4);
  ihdr[8] = 8;  // bit depth
  ihdr[9] = 6;  // RGBA
  const stride = w * 4;
  const raw = Buffer.alloc((stride + 1) * h);
  for (let y = 0; y < h; y++) {
    raw[y * (stride + 1)] = 0;
    Buffer.from(rgba.buffer, rgba.byteOffset + y * stride, stride).copy(raw, y * (stride + 1) + 1);
  }
  const idat = zlib.deflateSync(raw, { level: 9 });
  fs.writeFileSync(file, Buffer.concat([
    sig,
    pngChunk('IHDR', ihdr),
    pngChunk('IDAT', idat),
    pngChunk('IEND', Buffer.alloc(0)),
  ]));
}

// ---------------------------------------------------------------- canvas
const clamp = (v, a, b) => v < a ? a : (v > b ? b : v);
const lerp = (a, b, t) => a + (b - a) * t;
const hex = (h) => {
  const n = parseInt(h.replace('#', ''), 16);
  return [((n >> 16) & 255) / 255, ((n >> 8) & 255) / 255, (n & 255) / 255];
};

class Canvas {
  constructor(w, h) {
    this.w = w;
    this.h = h;
    this.px = new Float32Array(w * h * 4);
  }

  blend(x, y, r, g, b, a) {
    if (a <= 0.0005) return;
    const i = (y * this.w + x) * 4;
    const da = this.px[i + 3];
    const oa = a + da * (1 - a);
    if (oa <= 0) return;
    this.px[i] = (r * a + this.px[i] * da * (1 - a)) / oa;
    this.px[i + 1] = (g * a + this.px[i + 1] * da * (1 - a)) / oa;
    this.px[i + 2] = (b * a + this.px[i + 2] * da * (1 - a)) / oa;
    this.px[i + 3] = oa;
  }

  paint(shape, colorFn, mul = 1) {
    const b = shape.bbox;
    const x0 = Math.max(0, Math.floor(b[0]));
    const y0 = Math.max(0, Math.floor(b[1]));
    const x1 = Math.min(this.w - 1, Math.ceil(b[2]));
    const y1 = Math.min(this.h - 1, Math.ceil(b[3]));
    for (let y = y0; y <= y1; y++) {
      for (let x = x0; x <= x1; x++) {
        const d = shape.d(x + 0.5, y + 0.5);
        const cov = clamp(0.5 - d, 0, 1);
        if (cov <= 0.002) continue;
        const c = colorFn(x + 0.5, y + 0.5);
        this.blend(x, y, c[0], c[1], c[2], (c[3] === undefined ? 1 : c[3]) * cov * mul);
      }
    }
  }

  toRGBA() {
    const out = new Uint8Array(this.w * this.h * 4);
    for (let i = 0; i < out.length; i++) {
      out[i] = Math.round(clamp(this.px[i], 0, 1) * 255);
    }
    return out;
  }
}

// ---------------------------------------------------------------- colors
const OUTLINE = hex('#161B28');
const WHITE = [1, 1, 1, 1];
const BLACK = [0, 0, 0, 1];

const PAL = {
  blueTop: hex('#5695FF'), blueBot: hex('#2864E6'), blueDark: hex('#183B9C'),
  redTop: hex('#F25B4A'), redBot: hex('#CF3325'), redDark: hex('#871D15'),
  goldTop: hex('#FFE070'), goldBot: hex('#F5B428'), goldDark: hex('#AE6F0E'),
  woodTop: hex('#C9864B'), woodBot: hex('#8D5228'), woodDark: hex('#532C12'),
  stoneTop: hex('#C6D0DE'), stoneBot: hex('#8A97AB'), stoneDark: hex('#525F73'),
  steelTop: hex('#9AA9BE'), steelBot: hex('#576479'), steelDark: hex('#2D3646'),
  cream: hex('#F8E9CC'), creamDark: hex('#D8C096'),
  orange: hex('#FF8A28'), orangeDark: hex('#C44E14'),
  purple: hex('#A66EFF'), purpleDark: hex('#6A3DC2'),
  green: hex('#5BD46E'), greenDark: hex('#2A8E40'),
  cyan: hex('#60E2F2'), cyanDark: hex('#2094B2'),
  skin: hex('#FFE0C2'), glove: hex('#7A4A2C'),
  grass: hex('#7DC03A'), grassDark: hex('#48821D'),
  dirtTop: hex('#6A4428'), dirtBot: hex('#422816'),
};

function solid(color) {
  const c = [color[0], color[1], color[2], color[3] === undefined ? 1 : color[3]];
  return () => c;
}

function vgrad(top, bottom, h) {
  return (x, y) => {
    const t = clamp(y / Math.max(1, h - 1), 0, 1);
    return [lerp(top[0], bottom[0], t), lerp(top[1], bottom[1], t), lerp(top[2], bottom[2], t), 1];
  };
}

function withAlpha(color, a) {
  return () => [color[0], color[1], color[2], a];
}

function mix(a, b, t) {
  return [lerp(a[0], b[0], t), lerp(a[1], b[1], t), lerp(a[2], b[2], t), 1];
}

// ---------------------------------------------------------------- shapes
function circle(cx, cy, r) {
  return {
    bbox: [cx - r - 2, cy - r - 2, cx + r + 2, cy + r + 2],
    d: (x, y) => Math.hypot(x - cx, y - cy) - r,
  };
}

function ellipse(cx, cy, rx, ry) {
  const k = Math.min(rx, ry);
  return {
    bbox: [cx - rx - 2, cy - ry - 2, cx + rx + 2, cy + ry + 2],
    d: (x, y) => (Math.hypot((x - cx) / rx, (y - cy) / ry) - 1) * k,
  };
}

function rrect(cx, cy, w, h, r) {
  const hw = w / 2, hh = h / 2;
  const rr = Math.min(r, hw, hh);
  return {
    bbox: [cx - hw - 2, cy - hh - 2, cx + hw + 2, cy + hh + 2],
    d: (x, y) => {
      const qx = Math.abs(x - cx) - (hw - rr);
      const qy = Math.abs(y - cy) - (hh - rr);
      return Math.hypot(Math.max(qx, 0), Math.max(qy, 0)) + Math.min(Math.max(qx, qy), 0) - rr;
    },
  };
}

function capsule(x1, y1, x2, y2, r) {
  const dx = x2 - x1, dy = y2 - y1;
  const len2 = Math.max(1e-6, dx * dx + dy * dy);
  return {
    bbox: [Math.min(x1, x2) - r - 2, Math.min(y1, y2) - r - 2, Math.max(x1, x2) + r + 2, Math.max(y1, y2) + r + 2],
    d: (x, y) => {
      const t = clamp(((x - x1) * dx + (y - y1) * dy) / len2, 0, 1);
      return Math.hypot(x - (x1 + dx * t), y - (y1 + dy * t)) - r;
    },
  };
}

function ring(cx, cy, r, thickness) {
  return {
    bbox: [cx - r - thickness, cy - r - thickness, cx + r + thickness, cy + r + thickness],
    d: (x, y) => Math.abs(Math.hypot(x - cx, y - cy) - r) - thickness / 2,
  };
}

function poly(points) {
  let minX = 1e9, minY = 1e9, maxX = -1e9, maxY = -1e9;
  for (const p of points) {
    minX = Math.min(minX, p[0]); maxX = Math.max(maxX, p[0]);
    minY = Math.min(minY, p[1]); maxY = Math.max(maxY, p[1]);
  }
  return {
    bbox: [minX - 2, minY - 2, maxX + 2, maxY + 2],
    d: (x, y) => {
      let d = 1e9;
      let s = 1;
      for (let i = 0, j = points.length - 1; i < points.length; j = i++) {
        const vix = points[i][0], viy = points[i][1];
        const vjx = points[j][0], vjy = points[j][1];
        const ex = vjx - vix, ey = vjy - viy;
        const wx = x - vix, wy = y - viy;
        const t = clamp((wx * ex + wy * ey) / Math.max(1e-6, ex * ex + ey * ey), 0, 1);
        const bx = wx - ex * t, by = wy - ey * t;
        d = Math.min(d, bx * bx + by * by);
        const c1 = y >= viy, c2 = y < vjy, c3 = ex * wy > ey * wx;
        if ((c1 && c2 && c3) || (!c1 && !c2 && !c3)) s = -s;
      }
      return s * Math.sqrt(d);
    },
  };
}

function starShape(cx, cy, ro, ri, points, rot = -Math.PI / 2) {
  const pts = [];
  for (let i = 0; i < points * 2; i++) {
    const a = rot + i * Math.PI / points;
    const r = i % 2 === 0 ? ro : ri;
    pts.push([cx + Math.cos(a) * r, cy + Math.sin(a) * r]);
  }
  return poly(pts);
}

function offsetShape(shape, by) {
  return { bbox: shape.bbox, d: (x, y) => shape.d(x, y) + by };
}

function outlined(cv, shape, fill, lw = 2, outline = OUTLINE, outlineAlpha = 1) {
  cv.paint(shape, solid(outline), outlineAlpha);
  cv.paint(offsetShape(shape, lw), fill);
}

function arcShape(cx, cy, r, thickness, a0, a1) {
  const base = ring(cx, cy, r, thickness);
  return {
    bbox: base.bbox,
    d: (x, y) => {
      let a = Math.atan2(y - cy, x - cx);
      let lo = a0, hi = a1;
      while (a < lo) a += Math.PI * 2;
      while (a > hi + Math.PI * 2) a -= Math.PI * 2;
      if (a <= hi) return base.d(x, y);
      // outside the arc: distance to the nearest rounded end
      const p0 = [cx + Math.cos(a0) * r, cy + Math.sin(a0) * r];
      const p1 = [cx + Math.cos(a1) * r, cy + Math.sin(a1) * r];
      return Math.min(Math.hypot(x - p0[0], y - p0[1]), Math.hypot(x - p1[0], y - p1[1])) - thickness / 2;
    },
  };
}

// ---------------------------------------------------------------- registry
const sprites = [];
function make(name, w, h, fn) {
  const cv = new Canvas(w, h);
  fn(cv);
  sprites.push({ name, w, h, cv });
}

// ---------------------------------------------------------------- bricks (2x res: 50x42, clean modular Reference style)
function drawBrick(cv, colors, state, key, w = 50, h = 42) {
  if (state === 0) {
    // Intact tiles: clean modular look without heavy grid lines so walls read as cohesive structures
    const base = rrect(w / 2, h / 2, w + 1, h + 1, 2);
    cv.paint(base, vgrad(colors[0], colors[1], h));
    if (key === 'blue') {
      // Smooth monolithic dark navy-slate tower (New Reference left tower)
      cv.paint(rrect(w / 2, 3, w, 4, 0), withAlpha(WHITE, 0.08));
      cv.paint(rrect(w / 2, h - 2.5, w, 3, 0), withAlpha(colors[2], 0.35));
    } else if (key === 'red') {
      // Clean warm modular panel with subtle bevel
      cv.paint(rrect(w / 2, 4, w - 4, 4, 2), withAlpha(WHITE, 0.24));
      cv.paint(rrect(w / 2, h - 3.5, w - 4, 4, 2), withAlpha(colors[2], 0.38));
      cv.paint(rrect(w / 2, h / 2, w - 2, h - 2, 4), withAlpha(colors[2], 0.14));
    } else if (key === 'wood') {
      cv.paint(rrect(w / 2, 4, w - 4, 4, 2), withAlpha(WHITE, 0.24));
      cv.paint(rrect(w / 2, h - 3.5, w - 4, 4, 2), withAlpha(colors[2], 0.42));
      for (const gx of [12, 25, 38]) {
        cv.paint(capsule(gx, 6, gx, h - 6, 1.1), withAlpha(colors[2], 0.25));
      }
    } else if (key === 'steel') {
      // Clean riveted steel armor module (New Reference bottom-right)
      cv.paint(rrect(w / 2, 4, w - 4, 4, 2), withAlpha(WHITE, 0.36));
      cv.paint(rrect(w / 2, h - 3.5, w - 4, 4, 2), withAlpha(colors[2], 0.48));
      cv.paint(capsule(10, 32, 34, 10, 3.5), withAlpha(WHITE, 0.16));
      for (const [rx, ry] of [[8, 8], [w - 8, 8], [8, h - 8], [w - 8, h - 8]]) {
        cv.paint(circle(rx, ry, 2.4), solid(colors[2]));
        cv.paint(circle(rx - 0.5, ry - 0.5, 1.1), withAlpha(WHITE, 0.7));
      }
    } else if (key === 'stone') {
      // Dark graphite armor block with clean inner bevel (New Reference dark square block)
      outlined(cv, rrect(w / 2, h / 2, w - 2, h - 2, 5), vgrad(colors[0], colors[1], h), 2);
      cv.paint(rrect(w / 2, h / 2, w - 12, h - 12, 3), withAlpha(colors[2], 0.32));
      cv.paint(rrect(w / 2, 5, w - 12, 3.5, 1.5), withAlpha(WHITE, 0.20));
    } else {
      cv.paint(rrect(w / 2, 4, w - 4, 4, 2), withAlpha(WHITE, 0.28));
      cv.paint(rrect(w / 2, h - 3.5, w - 4, 4, 2), withAlpha(colors[2], 0.42));
    }
  } else if (state === 1) {
    const base = rrect(w / 2, h / 2, w - 2, h - 2, 6);
    outlined(cv, base, vgrad(colors[0], colors[1], h), 2.8);
    const crack = withAlpha(hex('#0E131D'), 0.85);
    cv.paint(capsule(11, 9, 22, 26, 1.8), crack);
    cv.paint(capsule(22, 26, 16, 36, 1.6), crack);
    cv.paint(capsule(22, 26, 31, 32, 1.4), crack);
    cv.paint(capsule(35, 7, 29, 18, 1.5), crack);
    cv.paint(capsule(38, 22, 43, 33, 1.4), crack);
  } else {
    // rubble: chunky angled shards with crisp outlines
    const chunks = [
      [14, 24, 16, 12, 0.3], [31, 15, 14, 10, -0.4], [35, 32, 13, 9, 0.25], [13, 10, 9, 7, -0.1],
    ];
    for (const [x, y, cw, ch, rot] of chunks) {
      const pts = [];
      for (let i = 0; i < 4; i++) {
        const a = rot + i * Math.PI * 2 / 4 + 0.4;
        pts.push([x + Math.cos(a) * cw / 2, y + Math.sin(a) * ch / 2]);
      }
      outlined(cv, poly(pts), vgrad(colors[0], colors[1], h), 2);
    }
  }
}

const MATS = {
  // Left tower: deep slate-navy; Right castle: warm amber-wood / graphite / steel
  blue: [hex('#253450'), hex('#192338'), hex('#0D1320')],
  red: [hex('#E08A48'), hex('#B45B26'), hex('#6D3210')],
  wood: [PAL.woodTop, PAL.woodBot, PAL.woodDark],
  stone: [hex('#4B576B'), hex('#323B4C'), hex('#1B212E')],
  steel: [hex('#A4B4C9'), hex('#7A8BA3'), hex('#3C4759')],
  brick: [hex('#E66650'), hex('#C23E2E'), hex('#7A2016')],
};

for (const key of Object.keys(MATS)) {
  for (let state = 0; state < 3; state++) {
    make(`brick_${key}_${state}`, 50, 42, (cv) => drawBrick(cv, MATS[key], state, key));
  }
}

// beams (2x res: 200x32)
for (const key of ['wood', 'stone', 'steel']) {
  const colors = MATS[key];
  for (let state = 0; state < 3; state++) {
    make(`beam_${key}_${state}`, 200, 32, (cv) => {
      if (state < 2) {
        outlined(cv, rrect(100, 16, 196, 26, 7), vgrad(colors[0], colors[1], 32), 3.4);
        cv.paint(rrect(100, 8.5, 178, 5, 2.5), withAlpha(WHITE, 0.34));
        cv.paint(rrect(100, 24.5, 180, 4, 2), withAlpha(colors[2], 0.42));
        cv.paint(capsule(24, 17, 82, 17, 1.4), withAlpha(colors[2], 0.45));
        cv.paint(capsule(118, 17, 176, 17, 1.4), withAlpha(colors[2], 0.45));
        for (const bx of [18, 182]) {
          cv.paint(circle(bx, 16, 4.5), solid(colors[2]));
          cv.paint(circle(bx - 1, 15, 2), withAlpha(WHITE, 0.65));
        }
        if (state === 1) {
          cv.paint(capsule(80, 8, 92, 24, 1.6), withAlpha(hex('#2A1A12'), 0.75));
          cv.paint(capsule(140, 7, 148, 22, 1.5), withAlpha(hex('#2A1A12'), 0.7));
        }
      } else {
        for (let i = 0; i < 4; i++) {
          const x = 28 + i * 48;
          outlined(cv, poly([[x - 16, 20], [x + 14, 16], [x + 18, 26], [x - 12, 28]]), vgrad(colors[0], colors[1], 32), 2.2);
        }
      }
    });
  }
}

// barrels (explosive, 2x res: 64x80, Reference 2 col 5)
for (let state = 0; state < 3; state++) {
  make(`barrel_${state}`, 64, 80, (cv) => {
    if (state < 2) {
      outlined(cv, rrect(32, 42, 54, 68, 14), vgrad(PAL.redTop, PAL.redBot, 80), 4);
      cv.paint(rrect(22, 42, 14, 54, 6), withAlpha(WHITE, 0.20));
      for (const y of [19, 42, 65]) {
        outlined(cv, rrect(32, y, 58, 8, 3.5), vgrad(PAL.steelTop, PAL.steelDark, 80), 2.2);
      }
      cv.paint(rrect(32, 13, 44, 4, 2), withAlpha(WHITE, 0.35));
      // explosion star emblem (Reference 2)
      outlined(cv, starShape(32, 42, 14, 7, 8), solid(OUTLINE), 2);
      cv.paint(starShape(32, 42, 11, 5.5, 8), solid(PAL.goldTop));
      cv.paint(circle(32, 42, 4.5), solid(PAL.orange));
      if (state === 1) {
        cv.paint(capsule(15, 20, 24, 44, 1.8), withAlpha(hex('#2A0804'), 0.8));
        cv.paint(capsule(48, 28, 40, 52, 1.8), withAlpha(hex('#2A0804'), 0.75));
      }
    } else {
      for (const [x, y, w, h] of [[20, 60, 24, 12], [44, 56, 20, 16], [32, 24, 18, 10]]) {
        outlined(cv, rrect(x, y, w, h, 4), vgrad(PAL.redTop, PAL.redBot, 80), 2);
      }
      cv.paint(ellipse(32, 72, 24, 6), withAlpha(hex('#1A0B06'), 0.5));
    }
  });
}

// cart platform + spiked bumpers + wheels (2x res, Reference 1 & 2)
make('castle_platform', 720, 116, (cv) => {
  // Left & right bumper spikes (Reference 1 & 2 bottom right)
  outlined(cv, poly([[34, 46], [4, 60], [34, 74]]), vgrad(PAL.stoneTop, PAL.steelBot, 116), 3.4);
  outlined(cv, poly([[686, 46], [716, 60], [686, 74]]), vgrad(PAL.stoneTop, PAL.steelBot, 116), 3.4);
  // Heavy steel chassis beam
  outlined(cv, rrect(360, 62, 656, 72, 16), vgrad(PAL.steelTop, PAL.steelBot, 116), 4.5);
  // Warm wooden top deck
  outlined(cv, rrect(360, 26, 660, 30, 10), vgrad(PAL.woodTop, PAL.woodBot, 116), 4);
  cv.paint(rrect(360, 18, 610, 7, 3), withAlpha(WHITE, 0.32));
  // Bolted steel armor plates & rivets
  for (const x of [96, 228, 360, 492, 624]) {
    cv.paint(circle(x, 48, 4.5), solid(PAL.steelDark));
    cv.paint(circle(x - 1, 47, 2), withAlpha(WHITE, 0.65));
    cv.paint(circle(x, 78, 4.5), solid(PAL.steelDark));
    cv.paint(circle(x - 1, 77, 2), withAlpha(WHITE, 0.65));
  }
  for (const x of [160, 360, 560]) {
    outlined(cv, rrect(x, 62, 76, 38, 7), solid(PAL.steelDark), 2.5);
    cv.paint(circle(x, 62, 6), solid(PAL.steelTop));
  }
});

make('wheel', 128, 128, (cv) => {
  // Outer iron tire rim with 8 metallic rivets (Reference 1 & 2)
  outlined(cv, circle(64, 64, 58), vgrad(PAL.steelTop, PAL.steelDark, 128), 5);
  outlined(cv, circle(64, 64, 44), vgrad(PAL.woodTop, PAL.woodBot, 128), 4);
  // Inner dark shadow inside wheel
  cv.paint(circle(64, 64, 34), solid(hex('#3E2412')));
  for (let i = 0; i < 6; i++) {
    const a = i * Math.PI / 3;
    outlined(cv, capsule(64 + Math.cos(a) * 14, 64 + Math.sin(a) * 14,
      64 + Math.cos(a) * 40, 64 + Math.sin(a) * 40, 5.5), vgrad(PAL.woodTop, PAL.woodBot, 128), 2.2);
  }
  for (let i = 0; i < 8; i++) {
    const a = i * Math.PI / 4 + 0.2;
    const rx = 64 + Math.cos(a) * 51;
    const ry = 64 + Math.sin(a) * 51;
    cv.paint(circle(rx, ry, 3.6), solid(PAL.steelDark));
    cv.paint(circle(rx - 0.8, ry - 0.8, 1.6), withAlpha(WHITE, 0.75));
  }
  outlined(cv, circle(64, 64, 17), vgrad(PAL.steelTop, PAL.steelBot, 128), 3);
  outlined(cv, circle(64, 64, 9), vgrad(PAL.goldTop, PAL.goldDark, 128), 2.2);
});

make('flag', 56, 76, (cv) => {
  outlined(cv, capsule(12, 12, 12, 70, 3.6), solid(PAL.steelDark), 2.6);
  const flag = poly([[15, 14], [52, 24], [15, 42]]);
  outlined(cv, flag, vgrad(WHITE, [0.85, 0.88, 0.94, 1], 76), 3.2);
  cv.paint(circle(12, 10, 4.5), solid(PAL.goldTop));
});

// ---------------------------------------------------------------- units (2x res: 96x96, Reference 2 top row)
function drawBody(cv, cx, cy, color) {
  // stubby cute feet
  outlined(cv, ellipse(cx - 13, cy + 31, 10, 7.5), solid(color), 3.6);
  outlined(cv, ellipse(cx + 13, cy + 31, 10, 7.5), solid(color), 3.6);
  // plump pear-bean body
  const body = {
    bbox: [cx - 34, cy - 34, cx + 34, cy + 34],
    d: (x, y) => {
      const ny = (y - cy) / 31;
      const rx = 28 + Math.max(0, ny) * 3.5;
      return (Math.hypot((x - cx) / rx, ny) - 1) * 28;
    },
  };
  outlined(cv, body, vgrad(
    [Math.min(1, color[0] + 0.16), Math.min(1, color[1] + 0.16), Math.min(1, color[2] + 0.16), 1],
    [color[0] * 0.74, color[1] * 0.74, color[2] * 0.80, 1], 96), 4.4);
  // top-left glossy highlight
  cv.paint(ellipse(cx - 11, cy - 16, 9, 5.5), withAlpha(WHITE, 0.50));
  cv.paint(circle(cx - 17, cy - 10, 2.5), withAlpha(WHITE, 0.45));
}

function drawEyes(cv, cx, cy, state) {
  const sclera = (x, y, rx, ry) => {
    outlined(cv, ellipse(x, y, rx, ry), solid(WHITE), 2.4);
  };
  if (state === 'idle' || state === 'scared') {
    const big = state === 'scared' ? 1.12 : 1;
    sclera(cx - 11, cy - 2, 9.2 * big, 10.2 * big);
    sclera(cx + 11, cy - 2, 9.2 * big, 10.2 * big);
    const pr = state === 'scared' ? 2.8 : 4.5;
    const py = state === 'scared' ? cy - 3.5 : cy - 1.5;
    cv.paint(circle(cx - 9.5, py, pr), solid(OUTLINE));
    cv.paint(circle(cx + 12.5, py, pr), solid(OUTLINE));
    cv.paint(circle(cx - 11, py - 2.2, 1.7), solid(WHITE));
    cv.paint(circle(cx + 11, py - 2.2, 1.7), solid(WHITE));
    if (state === 'scared') {
      // worried slanted brows + shocked O mouth (Reference 1 red defenders)
      cv.paint(capsule(cx - 20, cy - 14, cx - 6, cy - 18, 1.6), solid(OUTLINE));
      cv.paint(capsule(cx + 6, cy - 18, cx + 20, cy - 14, 1.6), solid(OUTLINE));
      outlined(cv, ellipse(cx, cy + 12, 4.2, 5.2), solid(hex('#4A1818')), 1.8);
    } else {
      // cute cheerful little smile
      cv.paint(arcShape(cx, cy + 9, 5.5, 2.2, 0.35, Math.PI - 0.35), solid(OUTLINE));
    }
  } else if (state === 'happy') {
    sclera(cx - 11, cy - 2, 9.2, 10);
    sclera(cx + 11, cy - 2, 9.2, 10);
    cv.paint(arcShape(cx - 11, cy + 1, 5.5, 2.4, Math.PI + 0.35, Math.PI * 2 - 0.35), solid(OUTLINE));
    cv.paint(arcShape(cx + 11, cy + 1, 5.5, 2.4, Math.PI + 0.35, Math.PI * 2 - 0.35), solid(OUTLINE));
    cv.paint(arcShape(cx, cy + 8, 6.5, 2.4, 0.25, Math.PI - 0.25), solid(OUTLINE));
  } else if (state === 'dead') {
    sclera(cx - 11, cy - 2, 9.4, 9.4);
    sclera(cx + 11, cy - 2, 9.4, 9.4);
    for (const sx of [-1, 1]) {
      const ex = cx + sx * 11;
      cv.paint(capsule(ex - 5, cy - 7, ex + 5, cy + 3, 2.0), solid(OUTLINE));
      cv.paint(capsule(ex - 5, cy + 3, ex + 5, cy - 7, 2.0), solid(OUTLINE));
    }
    cv.paint(capsule(cx - 6, cy + 12, cx + 6, cy + 12, 1.8), solid(OUTLINE));
  }
}

const STEEL = vgrad(PAL.steelTop, PAL.steelBot, 96);
const WOOD = vgrad(PAL.woodTop, PAL.woodBot, 96);

function drawGear(cv, id) {
  const cx = 48, cy = 48;
  switch (id) {
    case 'bombardier': {
      // Steel army dome helmet (Reference 2 #1)
      outlined(cv, ellipse(cx, cy - 25, 24, 15), STEEL, 3.8);
      outlined(cv, rrect(cx, cy - 16, 52, 8, 4), solid(PAL.steelDark), 2.6);
      cv.paint(ellipse(cx - 8, cy - 31, 8, 3.5), withAlpha(WHITE, 0.4));
      // Big round black iron bomb + glowing spark
      outlined(cv, circle(cx + 26, cy + 14, 15), vgrad(hex('#444854'), hex('#1D202A'), 96), 3.6);
      cv.paint(circle(cx + 21, cy + 9, 4.2), withAlpha(WHITE, 0.45));
      cv.paint(capsule(cx + 34, cy + 2, cx + 40, cy - 6, 2.4), solid(hex('#7D5328')));
      cv.paint(starShape(cx + 42, cy - 8, 6.5, 2.5, 4), solid(PAL.orange));
      cv.paint(circle(cx + 42, cy - 8, 2.5), solid(PAL.goldTop));
      cv.paint(circle(cx + 16, cy + 12, 5.5), solid(PAL.glove));
      break;
    }
    case 'triplet': {
      // Viking horned helmet + wooden Y-slingshot (Reference 1 & Reference 2 #2)
      outlined(cv, ellipse(cx, cy - 24, 22, 14), STEEL, 3.6);
      outlined(cv, rrect(cx, cy - 16, 46, 7, 3.5), solid(PAL.steelDark), 2.4);
      // Curved ivory horns
      outlined(cv, poly([[cx - 19, cy - 20], [cx - 33, cy - 32], [cx - 28, cy - 41], [cx - 14, cy - 28]]),
        vgrad(PAL.cream, PAL.creamDark, 96), 3);
      outlined(cv, poly([[cx + 19, cy - 20], [cx + 33, cy - 32], [cx + 28, cy - 41], [cx + 14, cy - 28]]),
        vgrad(PAL.cream, PAL.creamDark, 96), 3);
      // Wooden Y-slingshot held right
      outlined(cv, capsule(cx + 26, cy + 22, cx + 26, cy + 6, 3.5), WOOD, 2.4);
      outlined(cv, capsule(cx + 26, cy + 7, cx + 18, cy - 8, 3.2), WOOD, 2.2);
      outlined(cv, capsule(cx + 26, cy + 7, cx + 35, cy - 8, 3.2), WOOD, 2.2);
      cv.paint(capsule(cx + 18, cy - 7, cx + 35, cy - 7, 1.5), solid(PAL.creamDark));
      cv.paint(circle(cx + 26, cy + 16, 5), solid(PAL.glove));
      break;
    }
    case 'driller': {
      // Yellow miner hard-hat with glowing headlamp + spiral drill (Reference 2 #3)
      outlined(cv, ellipse(cx, cy - 24, 22, 15), vgrad(PAL.goldTop, PAL.goldBot, 96), 3.6);
      outlined(cv, rrect(cx, cy - 15, 50, 7, 3.5), solid(PAL.goldDark), 2.4);
      outlined(cv, circle(cx + 2, cy - 26, 7.5), solid(PAL.steelDark), 2.4);
      cv.paint(circle(cx + 2, cy - 26, 4.8), solid(hex('#FFF4B0')));
      // Spiral drill
      outlined(cv, rrect(cx + 19, cy + 16, 13, 16, 4), solid(PAL.goldBot), 2.6);
      outlined(cv, poly([[cx + 24, cy + 8], [cx + 46, cy + 16], [cx + 24, cy + 24]]), STEEL, 3);
      cv.paint(capsule(cx + 28, cy + 11, cx + 32, cy + 21, 1.5), solid(PAL.steelDark));
      cv.paint(capsule(cx + 35, cy + 13, cx + 38, cy + 19, 1.3), solid(PAL.steelDark));
      cv.paint(circle(cx + 16, cy + 15, 5), solid(PAL.glove));
      break;
    }
    case 'sniper': {
      // Tactical red-visor goggle + long scoped sniper rifle (Reference 2 #4)
      outlined(cv, rrect(cx + 2, cy - 11, 44, 15, 6), vgrad(PAL.steelTop, PAL.steelDark, 96), 3);
      cv.paint(rrect(cx + 4, cy - 11, 34, 6, 3), solid(PAL.redTop));
      cv.paint(rrect(cx + 4, cy - 12, 26, 2, 1), solid(hex('#FFD0C8')));
      // Scoped rifle
      outlined(cv, rrect(cx + 22, cy + 14, 24, 8, 3), WOOD, 2.6);
      outlined(cv, capsule(cx + 22, cy + 11, cx + 46, cy + 9, 3.2), solid(PAL.steelDark), 2.4);
      outlined(cv, rrect(cx + 30, cy + 4, 14, 6, 2), solid(PAL.steelTop), 2);
      cv.paint(circle(cx + 18, cy + 16, 5), solid(PAL.glove));
      break;
    }
    case 'pyro': {
      // Flame hood cloak wrapping around head + lit torch (Reference 2 #5)
      const hood = poly([
        [cx - 31, cy + 4], [cx - 28, cy - 22], [cx - 10, cy - 42],
        [cx + 1, cy - 33], [cx + 13, cy - 43], [cx + 28, cy - 20],
        [cx + 31, cy + 4], [cx + 22, cy + 12], [cx - 22, cy + 12],
      ]);
      outlined(cv, hood, vgrad(PAL.orange, PAL.redBot, 96), 3.6);
      cv.paint(poly([[cx - 22, cy + 2], [cx - 18, cy - 18], [cx - 6, cy - 31], [cx + 9, cy - 32], [cx + 20, cy - 16], [cx + 22, cy + 2]]),
        withAlpha(PAL.goldTop, 0.45));
      // Lit torch / bottle
      outlined(cv, capsule(cx + 28, cy + 26, cx + 34, cy + 6, 4), WOOD, 2.4);
      outlined(cv, poly([[cx + 30, cy + 6], [cx + 36, cy - 10], [cx + 41, cy + 2], [cx + 45, cy - 6], [cx + 42, cy + 8]]),
        vgrad(PAL.goldTop, PAL.orange, 96), 2.2);
      cv.paint(circle(cx + 36, cy + 2, 3.5), solid(WHITE));
      cv.paint(circle(cx + 24, cy + 18, 5), solid(PAL.glove));
      break;
    }
    case 'barrel': {
      // Oak barrel held in front (Reference 2 #6)
      outlined(cv, rrect(cx + 2, cy + 16, 56, 38, 13), WOOD, 3.8);
      for (const y of [cy + 4, cy + 16, cy + 28]) {
        outlined(cv, rrect(cx + 2, y, 58, 6, 3), solid(PAL.steelDark), 2);
      }
      cv.paint(rrect(cx + 2, cy + 8, 44, 4, 2), withAlpha(WHITE, 0.28));
      outlined(cv, circle(cx - 22, cy + 12, 6.5), solid(PAL.glove), 2.4);
      outlined(cv, circle(cx + 26, cy + 12, 6.5), solid(PAL.glove), 2.4);
      break;
    }
    case 'tank': {
      // Armored steel tank treads + dome helmet + big kite shield (Reference 2 #7)
      outlined(cv, rrect(cx, cy + 28, 56, 18, 8), vgrad(PAL.steelTop, PAL.steelDark, 96), 3.4);
      for (const tx of [cx - 16, cx, cx + 16]) {
        cv.paint(circle(tx, cy + 28, 5), solid(PAL.steelDark));
        cv.paint(circle(tx, cy + 28, 2.2), solid(PAL.steelTop));
      }
      outlined(cv, ellipse(cx, cy - 24, 23, 15), STEEL, 3.6);
      outlined(cv, rrect(cx, cy - 15, 48, 7, 3.5), solid(PAL.steelDark), 2.2);
      const shield = poly([[cx - 38, cy - 4], [cx - 14, cy - 4], [cx - 14, cy + 16], [cx - 26, cy + 28], [cx - 38, cy + 16]]);
      outlined(cv, shield, vgrad(PAL.stoneTop, PAL.steelBot, 96), 3.4);
      cv.paint(circle(cx - 26, cy + 10, 4.5), solid(PAL.goldBot));
      break;
    }
    case 'engineer': {
      // Blue mechanic cap + chrome open-end wrench (Reference 2 #8)
      outlined(cv, ellipse(cx, cy - 23, 21, 14), vgrad(PAL.blueTop, PAL.blueBot, 96), 3.6);
      outlined(cv, rrect(cx + 5, cy - 15, 32, 7, 3.5), solid(PAL.blueDark), 2.4);
      cv.paint(ellipse(cx - 6, cy - 28, 7, 3), withAlpha(WHITE, 0.35));
      outlined(cv, capsule(cx + 22, cy + 22, cx + 38, cy + 4, 4), vgrad(PAL.stoneTop, PAL.steelTop, 96), 2.8);
      outlined(cv, arcShape(cx + 41, cy + 1, 8.5, 5.5, -1.2, 2.0), solid(PAL.stoneTop), 2.2);
      cv.paint(circle(cx + 22, cy + 20, 5.2), solid(PAL.glove));
      break;
    }
  }
}

make('unit_body', 96, 96, (cv) => drawBody(cv, 48, 48, [1, 1, 1]));
for (const id of ['bombardier', 'triplet', 'driller', 'sniper', 'pyro', 'barrel', 'tank', 'engineer']) {
  make(`gear_${id}`, 96, 96, (cv) => drawGear(cv, id));
}
for (const state of ['idle', 'scared', 'happy', 'dead']) {
  make(`eyes_${state}`, 64, 36, (cv) => drawEyes(cv, 32, 18, state));
}

// portraits (HUD) - rendered cleanly at full 96x96 (no nearest-neighbor blur!)
function makePortrait(id) {
  const cv = new Canvas(96, 96);
  drawBody(cv, 48, 50, PAL.blueBot);
  drawGear(cv, id);
  drawEyes(cv, 48, 53, 'idle');
  sprites.push({ name: `portrait_${id}`, w: 96, h: 96, cv });
}
for (const id of ['bombardier', 'triplet', 'driller', 'sniper', 'pyro', 'barrel', 'tank', 'engineer']) {
  makePortrait(id);
}

// ---------------------------------------------------------------- projectiles (2x res, New Reference)
make('proj_bomb', 64, 64, (cv) => {
  // Round glossy black bomb with metallic collar and bright sparkling fuse
  outlined(cv, rrect(41, 23, 12, 10, 3), vgrad(PAL.steelTop, PAL.steelDark, 64), 2.4);
  outlined(cv, circle(29, 36, 18), vgrad(hex('#464B58'), hex('#1A1D26'), 64), 3.6);
  cv.paint(ellipse(22, 28, 6, 4), withAlpha(WHITE, 0.45));
  cv.paint(capsule(44, 19, 50, 13, 2.2), solid(hex('#8D6133')));
  cv.paint(starShape(52, 11, 9.5, 3.2, 6), solid(PAL.orange));
  cv.paint(starShape(52, 11, 6.5, 2.2, 6), solid(PAL.goldTop));
  cv.paint(circle(52, 11, 3.2), solid(WHITE));
});
make('proj_pellet', 28, 28, (cv) => {
  outlined(cv, circle(14, 14, 10), vgrad(PAL.steelTop, hex('#2B303C'), 28), 3);
  cv.paint(circle(10.5, 10.5, 3), withAlpha(WHITE, 0.6));
});
make('proj_drill', 84, 40, (cv) => {
  // Flame exhaust left, winged rocket body, spiral silver drill nose right (Reference 2)
  cv.paint(poly([[20, 12], [2, 20], [20, 28]]), solid(PAL.orange));
  cv.paint(poly([[20, 16], [8, 20], [20, 24]]), solid(PAL.goldTop));
  // Rocket fins
  outlined(cv, poly([[20, 12], [12, 4], [32, 12]]), vgrad(PAL.redTop, PAL.redBot, 40), 2.4);
  outlined(cv, poly([[20, 28], [12, 36], [32, 28]]), vgrad(PAL.redTop, PAL.redBot, 40), 2.4);
  // Rocket body
  outlined(cv, rrect(36, 20, 34, 18, 7), vgrad(PAL.blueTop, PAL.blueBot, 40), 3);
  cv.paint(rrect(36, 15, 26, 4, 2), withAlpha(WHITE, 0.4));
  // Conical drill tip
  outlined(cv, poly([[52, 10], [80, 20], [52, 30]]), vgrad(PAL.stoneTop, PAL.steelBot, 40), 3);
  cv.paint(capsule(57, 13, 62, 27, 1.6), solid(PAL.steelDark));
  cv.paint(capsule(65, 15, 69, 25, 1.4), solid(PAL.steelDark));
});
make('proj_laser', 68, 20, (cv) => {
  outlined(cv, capsule(8, 10, 60, 10, 6.4), solid(PAL.redTop), 3);
  cv.paint(capsule(14, 10, 54, 10, 3.2), solid(hex('#FFE8E2')));
});
make('proj_molotov', 44, 64, (cv) => {
  outlined(cv, rrect(22, 38, 28, 36, 10), vgrad(hex('#64C27D'), hex('#36844D'), 64), 3.6);
  cv.paint(rrect(22, 32, 12, 14, 4), solid(hex('#265B34')));
  cv.paint(capsule(24, 26, 28, 12, 3.6), solid(PAL.cream));
  outlined(cv, poly([[28, 16], [38, 4], [36, 16], [42, 10], [38, 22]]), vgrad(PAL.goldTop, PAL.orange, 64), 2.4);
  cv.paint(rrect(18, 48, 14, 8, 3), withAlpha(WHITE, 0.4));
});
make('proj_barrel', 64, 64, (cv) => {
  outlined(cv, rrect(32, 32, 50, 54, 13), vgrad(PAL.woodTop, PAL.woodBot, 64), 3.8);
  for (const y of [16, 32, 48]) outlined(cv, rrect(32, y, 54, 6, 2.5), solid(PAL.steelDark), 2);
  // Metal spikes (Reference 2 bottom left)
  outlined(cv, poly([[7, 22], [1, 26], [7, 30]]), solid(PAL.stoneTop), 1.8);
  outlined(cv, poly([[57, 34], [63, 38], [57, 42]]), solid(PAL.stoneTop), 1.8);
  cv.paint(rrect(32, 11, 36, 5, 2), withAlpha(WHITE, 0.35));
});
make('proj_orb', 56, 56, (cv) => {
  outlined(cv, circle(28, 28, 20), vgrad(PAL.cyan, PAL.purple, 56), 3.8);
  cv.paint(ring(28, 28, 14, 3), withAlpha(WHITE, 0.8));
  cv.paint(circle(20, 20, 5), withAlpha(WHITE, 0.85));
});
make('proj_hammer', 52, 52, (cv) => {
  outlined(cv, rrect(26, 16, 40, 18, 6), vgrad(PAL.steelTop, PAL.steelBot, 52), 3.6);
  outlined(cv, capsule(26, 28, 26, 46, 4.4), solid(PAL.woodBot), 3);
  cv.paint(rrect(26, 10, 24, 5, 2), withAlpha(WHITE, 0.45));
});

// ---------------------------------------------------------------- gates (vertical glowing oval portal, New Reference)
const GATE_COLORS = {
  x2: [PAL.goldTop, PAL.goldBot],
  x3: [PAL.goldTop, PAL.goldBot],
  fire: [hex('#FFC857'), PAL.orange],
  giant: [hex('#CFAEFF'), PAL.purple],
  pierce: [PAL.stoneTop, PAL.steelBot],
  speed: [hex('#9AF294'), PAL.green],
};

function ovalRing(cx, cy, rx, ry, thickness) {
  const k = Math.min(rx, ry);
  return {
    bbox: [cx - rx - thickness - 2, cy - ry - thickness - 2, cx + rx + thickness + 2, cy + ry + thickness + 2],
    d: (x, y) => Math.abs((Math.hypot((x - cx) / rx, (y - cy) / ry) - 1) * k) - thickness / 2,
  };
}

for (const key of Object.keys(GATE_COLORS)) {
  const [top, bot] = GATE_COLORS[key];
  make(`gate_${key}`, 120, 190, (cv) => {
    // Soft multi-layered vertical portal glow
    cv.paint(ellipse(60, 95, 52, 86), withAlpha(top, 0.14));
    cv.paint(ellipse(60, 95, 42, 74), withAlpha(bot, 0.16));
    cv.paint(ovalRing(60, 95, 36, 70, 18), withAlpha(top, 0.34));
    cv.paint(ovalRing(60, 95, 36, 70, 9), vgrad(top, bot, 190));
    cv.paint(ovalRing(60, 95, 34, 67, 3.6), withAlpha(WHITE, 0.85));
    cv.paint(ovalRing(60, 95, 25, 54, 4), withAlpha(top, 0.35));
    for (const [sx, sy, sr] of [[24, 52, 6], [96, 46, 5.5], [22, 138, 5], [95, 144, 6.5]]) {
      cv.paint(starShape(sx, sy, sr, sr * 0.35, 4), withAlpha(WHITE, 0.9));
    }
  });
}

function drawX(cv, cx, cy, size, color, lw) {
  cv.paint(capsule(cx - size, cy - size, cx + size, cy + size, lw), solid(color));
  cv.paint(capsule(cx - size, cy + size, cx + size, cy - size, lw), solid(color));
}
function drawPolyline(cv, pts, lw, color) {
  for (let i = 1; i < pts.length; i++) {
    cv.paint(capsule(pts[i - 1][0], pts[i - 1][1], pts[i][0], pts[i][1], lw), solid(color));
  }
}
function drawDigit(cv, cx, cy, digit, color, lw) {
  if (digit === '2') {
    drawPolyline(cv, [
      [cx - 10, cy - 13], [cx - 3, cy - 19], [cx + 6, cy - 19], [cx + 11, cy - 11],
      [cx + 10, cy - 3], [cx - 11, cy + 17], [cx + 12, cy + 17],
    ], lw, color);
  } else if (digit === '3') {
    drawPolyline(cv, [
      [cx - 10, cy - 14], [cx - 2, cy - 19], [cx + 8, cy - 17], [cx + 10, cy - 9],
      [cx + 4, cy - 1], [cx - 3, cy - 1], [cx + 6, cy + 1], [cx + 11, cy + 9],
      [cx + 6, cy + 18], [cx - 4, cy + 19], [cx - 11, cy + 14],
    ], lw, color);
  }
}

function balloon(key, label) {
  // Center badge rendered right inside the glowing portal (no balloon/string)
  make(`balloon_${key}`, 96, 96, (cv) => {
    const [top, bot] = GATE_COLORS[key] || [PAL.goldTop, PAL.goldBot];
    if (label === 'x2' || label === 'x3') {
      drawX(cv, 32, 52, 10, OUTLINE, 6.6);
      drawX(cv, 32, 52, 10, top, 3.6);
      const d = label === 'x2' ? '2' : '3';
      drawDigit(cv, 62, 47, d, OUTLINE, 6.6);
      drawDigit(cv, 62, 47, d, top, 3.6);
    } else if (label === 'fire') {
      outlined(cv, poly([[48, 18], [64, 42], [56, 40], [66, 68], [48, 60], [30, 70], [30, 42], [38, 44], [37, 26]]),
        vgrad(PAL.goldTop, PAL.orange, 96), 4);
      cv.paint(circle(48, 52, 8), solid(WHITE));
    } else if (label === 'giant') {
      cv.paint(capsule(48, 72, 48, 34, 7), solid(OUTLINE));
      cv.paint(poly([[48, 16], [72, 44], [24, 44]]), solid(OUTLINE));
      cv.paint(capsule(48, 68, 48, 36, 4), solid(top));
      cv.paint(poly([[48, 21], [67, 41], [29, 41]]), solid(top));
    } else if (label === 'pierce') {
      outlined(cv, poly([[48, 16], [70, 66], [48, 56], [26, 66]]), vgrad(WHITE, bot, 96), 3.8);
      cv.paint(capsule(48, 24, 48, 60, 2.6), solid(WHITE));
    } else if (label === 'speed') {
      for (const dx of [-10, 8]) {
        cv.paint(capsule(48 + dx, 28, 30 + dx, 48, 5.5), solid(OUTLINE));
        cv.paint(capsule(30 + dx, 48, 48 + dx, 68, 5.5), solid(OUTLINE));
      }
      for (const dx of [-10, 8]) {
        cv.paint(capsule(48 + dx, 28, 30 + dx, 48, 2.8), solid(top));
        cv.paint(capsule(30 + dx, 48, 48 + dx, 68, 2.8), solid(top));
      }
    }
  });
}
balloon('x2', 'x2');
balloon('x3', 'x3');
balloon('fire', 'fire');
balloon('giant', 'giant');
balloon('pierce', 'pierce');
balloon('speed', 'speed');

// ---------------------------------------------------------------- fx (comic puffs + glow, Reference 1 & 2)
make('fx_burst', 144, 144, (cv) => {
  outlined(cv, starShape(72, 72, 60, 32, 11), vgrad(PAL.goldTop, PAL.orange, 144), 4, PAL.orangeDark);
  outlined(cv, starShape(72, 72, 38, 22, 8), solid(PAL.goldTop), 2.8, PAL.orangeDark);
  cv.paint(circle(72, 72, 18), solid(WHITE));
  for (let i = 0; i < 6; i++) {
    const a = i * Math.PI / 3 + 0.3;
    const x = 72 + Math.cos(a) * 50;
    const y = 72 + Math.sin(a) * 50;
    cv.paint(circle(x, y, 8), withAlpha(WHITE, 0.85));
  }
});
make('fx_smoke', 76, 76, (cv) => {
  // Fluffy comic cartoon cloud puff with crisp dark outline (Reference 1 & 2)
  const puffs = [[28, 42, 18], [46, 36, 17], [38, 24, 15], [44, 48, 13], [22, 32, 13]];
  for (const [x, y, r] of puffs) cv.paint(circle(x, y, r + 3), solid(OUTLINE));
  for (const [x, y, r] of puffs) cv.paint(circle(x, y, r), solid(hex('#DCE2EA')));
  for (const [x, y, r] of [[28, 39, 14], [45, 33, 14], [38, 22, 13], [22, 30, 10]]) {
    cv.paint(circle(x, y, r), solid(hex('#F8F9FC')));
  }
  cv.paint(circle(36, 20, 7), solid(WHITE));
});
make('fx_dust', 72, 56, (cv) => {
  // Outlined dusty impact puff + tiny flying pebbles (Reference 2 bottom middle)
  const puffs = [[24, 34, 14], [38, 28, 15], [50, 34, 13], [36, 38, 13]];
  for (const [x, y, r] of puffs) cv.paint(circle(x, y, r + 2.6), solid(OUTLINE));
  for (const [x, y, r] of puffs) cv.paint(circle(x, y, r), solid(hex('#CBBBA0')));
  for (const [x, y, r] of [[25, 31, 10], [38, 25, 12], [49, 31, 9]]) {
    cv.paint(circle(x, y, r), solid(hex('#EDE4D4')));
  }
  outlined(cv, circle(10, 14, 3.5), solid(PAL.woodBot), 1.5);
  outlined(cv, circle(62, 16, 3.2), solid(PAL.woodBot), 1.5);
});
make('fx_spark', 24, 24, (cv) => {
  cv.paint(starShape(12, 12, 10.5, 3.4, 4), solid(PAL.goldTop));
  cv.paint(circle(12, 12, 3.2), solid(WHITE));
});
make('fx_star', 36, 36, (cv) => {
  outlined(cv, starShape(18, 18, 15, 6.8, 5), solid(PAL.goldTop), 2.2);
  cv.paint(circle(18, 18, 3), withAlpha(WHITE, 0.85));
});
make('fx_confetti', 16, 16, (cv) => {
  outlined(cv, rrect(8, 8, 12, 7, 2), solid(PAL.goldTop), 1.4);
});
make('fx_ring', 96, 96, (cv) => {
  cv.paint(ring(48, 48, 39, 6), withAlpha(WHITE, 0.9));
  cv.paint(ring(48, 48, 30, 3), withAlpha(PAL.goldTop, 0.7));
});
make('fx_glow', 96, 96, (cv) => {
  for (let r = 45; r > 0; r -= 1.5) {
    cv.paint(circle(48, 48, r), withAlpha(PAL.goldTop, 0.036));
  }
});
make('fx_dot', 16, 16, (cv) => {
  cv.paint(circle(8, 8, 7.2), withAlpha(WHITE, 0.25));
  cv.paint(circle(8, 8, 4.6), solid(WHITE));
});
make('fx_shadow', 80, 20, (cv) => {
  cv.paint(ellipse(40, 10, 36, 7), withAlpha(hex('#0A0F1A'), 0.34));
});
make('fx_cloud', 300, 120, (cv) => {
  for (const [x, y, r] of [[78, 72, 42], [142, 56, 50], [210, 70, 40], [254, 78, 28]]) {
    cv.paint(circle(x, y, r), withAlpha(hex('#EFE6DA'), 0.92));
  }
  cv.paint(ellipse(150, 92, 118, 20), withAlpha(hex('#EFE6DA'), 0.92));
  for (const [x, y, r] of [[78, 66, 38], [142, 48, 46], [210, 64, 36], [254, 74, 24]]) {
    cv.paint(circle(x, y, r), withAlpha(WHITE, 0.96));
  }
  cv.paint(ellipse(150, 84, 110, 18), withAlpha(WHITE, 0.96));
});
make('fx_hand', 64, 76, (cv) => {
  outlined(cv, rrect(32, 50, 34, 32, 11), solid(PAL.skin), 3.2);
  for (let i = 0; i < 4; i++) {
    outlined(cv, capsule(19 + i * 8.5, 40, 19 + i * 8.5, 20 - Math.abs(1.5 - i) * 3, 4.2), solid(PAL.skin), 2.5);
  }
  outlined(cv, capsule(13, 56, 6, 44, 4.2), solid(PAL.skin), 2.5);
});
for (const [name, colors] of [
  ['wood', MATS.wood], ['stone', MATS.stone], ['steel', MATS.steel],
  ['brick', MATS.brick], ['blue', MATS.blue], ['red', MATS.red],
]) {
  make(`fx_shard_${name}`, 24, 24, (cv) => {
    const pts = [[5, 7], [19, 4], [21, 17], [8, 20]];
    outlined(cv, poly(pts), vgrad(colors[0], colors[1], 24), 2);
  });
}

// ---------------------------------------------------------------- floating islands (New Reference)
make('island_rock', 520, 260, (cv) => {
  // Glowing blue-cyan crystals protruding underneath
  const drawCrystal = (cx, cy, w, h) => {
    for (let r = h * 0.9; r > 6; r -= 5) {
      cv.paint(circle(cx, cy + h * 0.25, r), withAlpha(PAL.cyan, 0.032));
    }
    const pts = [[cx, cy - h * 0.2], [cx + w * 0.5, cy + h * 0.15], [cx + w * 0.22, cy + h], [cx, cy + h * 1.12], [cx - w * 0.24, cy + h], [cx - w * 0.5, cy + h * 0.15]];
    outlined(cv, poly(pts), vgrad(hex('#A8FFFF'), hex('#1BB8E8'), 260), 3.4);
    cv.paint(poly([[cx, cy - h * 0.12], [cx + w * 0.35, cy + h * 0.18], [cx, cy + h * 0.95]]), withAlpha(WHITE, 0.38));
  };
  drawCrystal(124, 152, 54, 72);
  drawCrystal(384, 154, 52, 68);
  drawCrystal(254, 156, 70, 92);

  // Faceted rocky underside
  const rock = poly([
    [32, 36], [488, 36], [500, 68], [462, 118], [404, 158], [332, 184],
    [256, 198], [176, 182], [108, 154], [52, 110], [24, 68],
  ]);
  outlined(cv, rock, vgrad(hex('#7D736B'), hex('#4C4540'), 260), 4.2);
  // Subtle shaded stone facets
  cv.paint(poly([[260, 42], [484, 42], [454, 114], [326, 178], [256, 190]]), withAlpha(hex('#2A2420'), 0.25));
  for (const [x1, y1, x2, y2] of [
    [130, 56, 165, 140], [290, 58, 275, 165], [380, 62, 345, 150], [180, 90, 210, 155],
  ]) {
    cv.paint(capsule(x1, y1, x2, y2, 2.2), withAlpha(hex('#241F1C'), 0.55));
  }
  // Hanging twisted dark roots
  const drawRoot = (pts, w) => {
    for (let i = 1; i < pts.length; i++) {
      cv.paint(capsule(pts[i - 1][0], pts[i - 1][1], pts[i][0], pts[i][1], w + 2), solid(OUTLINE));
    }
    for (let i = 1; i < pts.length; i++) {
      cv.paint(capsule(pts[i - 1][0], pts[i - 1][1], pts[i][0], pts[i][1], w), solid(hex('#5E391F')));
    }
  };
  drawRoot([[68, 40], [64, 96], [54, 148], [62, 188]], 3.2);
  drawRoot([[148, 42], [166, 98], [186, 144], [176, 178]], 3.0);
  drawRoot([[236, 40], [220, 88], [234, 132]], 2.6);
  drawRoot([[336, 42], [358, 96], [344, 146], [352, 176]], 3.0);
  drawRoot([[438, 40], [456, 98], [446, 152], [454, 186]], 3.2);
});

make('island_grass', 520, 96, (cv) => {
  // Lush overhanging grass cap (painted neutral-bright so apply_biome tints it cleanly)
  const pts = [
    [22, 40], [56, 20], [120, 14], [260, 12], [400, 14], [464, 20], [498, 40],
    [496, 64], [450, 56], [404, 70], [352, 58], [304, 72], [254, 60], [202, 74], [150, 58], [102, 70], [56, 56], [24, 64],
  ];
  outlined(cv, poly(pts), vgrad(WHITE, hex('#D2D2D2'), 96), 4);
  cv.paint(ellipse(260, 26, 200, 10), withAlpha(WHITE, 0.35));
  for (const [gx, gy, gh] of [[72, 24, 13], [146, 18, 15], [220, 16, 12], [310, 17, 14], [392, 18, 15], [446, 24, 12]]) {
    cv.paint(capsule(gx, gy, gx - 3, gy - gh, 2.2), solid(OUTLINE));
    cv.paint(capsule(gx, gy, gx - 3, gy - gh, 1.3), solid(hex('#E6E6E6')));
  }
});

make('bg_island', 260, 140, (cv) => {
  // Soft distant floating island silhouette for atmospheric parallax
  cv.paint(poly([[108, 92], [148, 92], [128, 132]]), withAlpha(hex('#8CE8FF'), 0.65));
  cv.paint(poly([[28, 42], [232, 42], [212, 86], [164, 108], [126, 114], [82, 104], [44, 82]]),
    vgrad(hex('#8E969E'), hex('#6C747E'), 140));
  cv.paint(poly([[22, 44], [54, 24], [130, 18], [206, 24], [238, 44], [220, 56], [170, 50], [130, 58], [86, 50], [42, 56]]),
    vgrad(hex('#94D066'), hex('#6AA844'), 140));
});

make('grass_tuft', 52, 32, (cv) => {
  for (const [x, h] of [[10, 16], [21, 26], [32, 20], [42, 14]]) {
    cv.paint(capsule(x, 31, x - 3, 31 - h, 3.4), solid(OUTLINE));
    cv.paint(capsule(x, 31, x - 3, 31 - h, 2.0), solid(PAL.grassDark));
    cv.paint(capsule(x + 1, 30, x - 1, 31 - h + 3, 1.1), solid(PAL.grass));
  }
});
make('flower', 28, 32, (cv) => {
  cv.paint(capsule(14, 14, 14, 30, 1.8), solid(PAL.grassDark));
  for (let i = 0; i < 5; i++) {
    const a = i * Math.PI * 2 / 5 + 0.3;
    outlined(cv, circle(14 + Math.cos(a) * 6, 12 + Math.sin(a) * 6, 4.6), solid(hex('#FFAED0')), 1.4);
  }
  outlined(cv, circle(14, 12, 3.6), solid(PAL.goldTop), 1.2);
});
make('bg_bird', 36, 18, (cv) => {
  cv.paint(capsule(4, 13, 15, 4, 1.8), solid(hex('#3A4A5E')));
  cv.paint(capsule(15, 4, 26, 13, 1.8), solid(hex('#3A4A5E')));
});
// ---------------------------------------------------------------- background
make('white_pixel', 16, 16, (cv) => {
  cv.paint(rrect(8, 8, 16, 16, 0), solid(WHITE));
});
make('circle', 32, 32, (cv) => {
  cv.paint(circle(16, 16, 16), solid(WHITE));
});
make('room_dark', 78, 58, (cv) => {
  outlined(cv, rrect(39, 29, 76, 56, 9), solid(hex('#2E1D14')), 2);
  cv.paint(rrect(39, 21, 66, 30, 6), withAlpha(hex('#1E120C'), 0.9));
  cv.paint(rrect(39, 47, 66, 10, 4), solid(hex('#6B4526')));
  cv.paint(rrect(39, 42, 60, 3, 1.5), solid(hex('#8A5E38')));
  cv.paint(rrect(39, 12, 52, 2, 1), withAlpha(WHITE, 0.10));
});
make('post_wood', 32, 180, (cv) => {
  outlined(cv, rrect(16, 90, 26, 174, 7), vgrad(PAL.woodTop, PAL.woodBot, 180), 3.4);
  cv.paint(capsule(11, 18, 11, 162, 1.6), withAlpha(PAL.woodDark, 0.5));
  cv.paint(capsule(21, 20, 21, 160, 1.6), withAlpha(WHITE, 0.18));
  cv.paint(circle(16, 14, 3.6), solid(PAL.steelDark));
  cv.paint(circle(16, 166, 3.6), solid(PAL.steelDark));
});
make('door', 112, 144, (cv) => {
  outlined(cv, rrect(56, 76, 98, 128, 16), vgrad(PAL.woodTop, PAL.woodBot, 144), 4.5);
  cv.paint(rrect(56, 80, 74, 92, 14), solid(hex('#22140E')));
  cv.paint(rrect(56, 40, 62, 10, 5), solid(hex('#160C08')));
  cv.paint(circle(80, 76, 4.8), solid(PAL.goldTop));
  cv.paint(capsule(56, 20, 56, 64, 1.8), withAlpha(PAL.woodDark, 0.6));
  cv.paint(rrect(56, 132, 66, 5, 2.5), withAlpha(WHITE, 0.28));
});

make('bg_gradient', 8, 256, (cv) => {
  for (let y = 0; y < 256; y++) {
    const t = y / 255;
    const a = Math.pow(t, 1.1);
    for (let x = 0; x < 8; x++) cv.blend(x, y, 1, 1, 1, a);
  }
});

function hills(name, w, h, baseY, amp, phase) {
  make(name, w, h, (cv) => {
    const pts = [[0, h]];
    for (let x = 0; x <= w; x += 20) {
      const y = baseY
        + Math.sin(x * 0.004 + phase) * amp
        + Math.sin(x * 0.011 + phase * 2.3) * amp * 0.35
        + Math.sin(x * 0.025 + 1.7) * amp * 0.12;
      pts.push([x, y]);
    }
    pts.push([w, h]);
    cv.paint(poly(pts), vgrad(WHITE, [0.76, 0.78, 0.80, 1], h));
  });
}
hills('bg_hills_far', 1800, 260, 120, 34, 0.8);
hills('bg_hills_near', 1800, 190, 76, 26, 2.1);

make('hazard_hill', 480, 200, (cv) => {
  const top = [];
  for (let x = 0; x <= 480; x += 12) {
    const t = Math.abs((x - 240) / 240);
    top.push([x, 60 + 62 * Math.pow(t, 1.6)]);
  }
  const shape = poly([[0, 200], ...top, [480, 200]]);
  cv.paint(shape, vgrad([0.98, 0.98, 0.98, 1], [0.72, 0.72, 0.72, 1], 200));
  for (let i = 1; i < top.length; i++) {
    cv.paint(capsule(top[i - 1][0], top[i - 1][1], top[i][0], top[i][1], 2.4), solid(OUTLINE));
  }
  for (let i = 0; i < 5; i++) {
    const x = 60 + i * 85;
    cv.paint(capsule(x, 150 - (i % 2) * 20, x - 3, 132 - (i % 2) * 20, 1.8), withAlpha([0.55, 0.55, 0.55, 1], 0.6));
  }
});

// ---------------------------------------------------------------- UI
make('ui_panel', 64, 64, (cv) => {
  outlined(cv, rrect(32, 32, 60, 60, 14), vgrad(PAL.cream, PAL.creamDark, 64), 3);
  cv.paint(rrect(32, 10, 46, 4, 2), withAlpha(WHITE, 0.55));
  cv.paint(rrect(32, 55, 48, 3, 1.5), withAlpha(PAL.woodDark, 0.16));
});
for (const [name, top, bot] of [
  ['gold', PAL.goldTop, PAL.goldBot],
  ['blue', PAL.blueTop, PAL.blueBot],
  ['red', PAL.redTop, PAL.redBot],
  ['green', PAL.green, PAL.greenDark],
  ['dark', hex('#3E4A62'), hex('#202736')],
]) {
  make(`ui_btn_${name}`, 48, 48, (cv) => {
    outlined(cv, rrect(24, 24, 44, 44, 12), vgrad(top, bot, 48), 3);
    cv.paint(rrect(24, 8.5, 32, 4, 2), withAlpha(WHITE, 0.48));
    cv.paint(rrect(24, 39.5, 32, 3.5, 1.5), withAlpha([0, 0, 0, 1], 0.22));
  });
}
make('ui_pill', 36, 36, (cv) => {
  outlined(cv, rrect(18, 18, 32, 32, 13), vgrad(PAL.cream, PAL.creamDark, 36), 2.8);
  cv.paint(rrect(18, 7, 20, 2.5, 1), withAlpha(WHITE, 0.45));
});
make('ui_pill_dark', 36, 36, (cv) => {
  outlined(cv, rrect(18, 18, 32, 32, 12), vgrad(hex('#3A4863'), hex('#1F2738'), 36), 2.8);
  cv.paint(rrect(18, 7, 20, 2.5, 1), withAlpha(WHITE, 0.25));
});
make('ui_vs_bar', 64, 36, (cv) => {
  outlined(cv, rrect(32, 18, 60, 32, 11), vgrad(hex('#394761'), hex('#1C2434'), 36), 3);
  cv.paint(rrect(32, 18, 50, 22, 8), solid(hex('#131924')));
  cv.paint(rrect(32, 6, 46, 2, 1), withAlpha(WHITE, 0.22));
});
make('ui_dock', 64, 64, (cv) => {
  // Light steel-blue metallic dock frame (New Reference bottom dock)
  outlined(cv, rrect(32, 32, 60, 60, 16), vgrad(hex('#9FB0C8'), hex('#6B7C96'), 64), 3.2);
  cv.paint(rrect(32, 32, 48, 48, 11), vgrad(hex('#4C5A70'), hex('#364154'), 64));
  cv.paint(rrect(32, 7.5, 44, 3, 1.5), withAlpha(WHITE, 0.38));
});
make('ui_bar_bg', 24, 24, (cv) => {
  outlined(cv, rrect(12, 12, 24, 24, 9), solid(hex('#262E40')), 2.2);
});
make('ui_bar_fill', 24, 24, (cv) => {
  outlined(cv, rrect(12, 12, 24, 24, 9), vgrad(PAL.green, PAL.greenDark, 24), 2);
});
make('ui_heart', 48, 48, (cv) => {
  outlined(cv, circle(16, 17, 11), solid(PAL.redTop), 3.4);
  outlined(cv, circle(32, 17, 11), solid(PAL.redTop), 3.4);
  outlined(cv, poly([[6, 20], [42, 20], [24, 41]]), solid(PAL.redTop), 3.4);
  cv.paint(circle(14, 14, 3), withAlpha(WHITE, 0.45));
});
make('ui_coin', 48, 48, (cv) => {
  outlined(cv, circle(24, 24, 20), vgrad(PAL.goldTop, PAL.goldBot, 48), 3.6);
  cv.paint(circle(24, 24, 13), solid(PAL.goldDark));
  cv.paint(starShape(24, 24, 9, 4, 5), solid(PAL.goldTop));
  cv.paint(circle(17, 16, 3), withAlpha(WHITE, 0.55));
});
make('ui_pause', 48, 48, (cv) => {
  outlined(cv, rrect(16, 24, 10, 28, 5), solid(WHITE), 2.8);
  outlined(cv, rrect(32, 24, 10, 28, 5), solid(WHITE), 2.8);
});
make('ui_lock', 44, 44, (cv) => {
  outlined(cv, ring(22, 17, 9, 5), solid(PAL.steelTop), 2.8);
  outlined(cv, rrect(22, 28, 30, 22, 7), vgrad(PAL.goldTop, PAL.goldBot, 44), 3.2);
  cv.paint(circle(22, 28, 3.2), solid(OUTLINE));
});
make('ui_check', 44, 44, (cv) => {
  outlined(cv, capsule(8, 22, 18, 33, 4), solid(PAL.green), 2.8);
  outlined(cv, capsule(18, 33, 36, 10, 4), solid(PAL.green), 2.8);
});
make('ui_star', 48, 48, (cv) => {
  outlined(cv, starShape(24, 24, 20, 9, 5), vgrad(PAL.goldTop, PAL.goldBot, 48), 3);
  cv.paint(circle(21, 19, 3.2), withAlpha(WHITE, 0.65));
});
make('ui_card', 76, 100, (cv) => {
  outlined(cv, rrect(38, 50, 72, 96, 12), vgrad(PAL.cream, PAL.creamDark, 100), 3);
  cv.paint(rrect(38, 16, 64, 22, 8), vgrad(PAL.blueTop, PAL.blueBot, 100));
});
make('ui_arrow_left', 44, 44, (cv) => {
  outlined(cv, poly([[30, 7], [14, 22], [30, 37]]), solid(WHITE), 3.4);
});
make('ui_arrow_right', 44, 44, (cv) => {
  outlined(cv, poly([[14, 7], [30, 22], [14, 37]]), solid(WHITE), 3.4);
});

// ---------------------------------------------------------------- castle decor (2x res, Reference 1)
make('room_open', 168, 128, (cv) => {
  // Clean framed wood/stone room recess with subtle crossed window mullions (New Reference)
  outlined(cv, rrect(84, 64, 156, 118, 14), vgrad(PAL.woodTop, PAL.woodBot, 128), 4.2);
  cv.paint(rrect(84, 64, 134, 96, 9), solid(hex('#1D1410')));
  cv.paint(rrect(84, 52, 124, 64, 6), withAlpha(hex('#0A0604'), 0.45));
  // Subtle wooden window mullions in background
  cv.paint(rrect(84, 64, 130, 6, 2), withAlpha(PAL.woodDark, 0.55));
  cv.paint(rrect(84, 64, 6, 94, 2), withAlpha(PAL.woodDark, 0.55));
  cv.paint(rrect(84, 12, 130, 4, 2), withAlpha(WHITE, 0.22));
});
make('balcony', 180, 26, (cv) => {
  outlined(cv, rrect(90, 13, 174, 20, 6), vgrad(PAL.woodTop, PAL.woodBot, 26), 3.2);
  for (const x of [24, 90, 156]) cv.paint(circle(x, 16, 3.6), solid(PAL.steelDark));
  cv.paint(rrect(90, 7, 144, 3.5, 1.5), withAlpha(WHITE, 0.35));
});
make('armor_plate', 56, 56, (cv) => {
  // Steel corner armor bracket with rivets (Reference 1 battlements)
  outlined(cv, rrect(28, 28, 48, 48, 8), vgrad(PAL.steelTop, PAL.steelBot, 56), 3.4);
  cv.paint(rrect(28, 11, 36, 4, 2), withAlpha(WHITE, 0.35));
  for (const [rx, ry] of [[14, 14], [42, 14], [14, 42], [42, 42]]) {
    cv.paint(circle(rx, ry, 3.2), solid(PAL.steelDark));
    cv.paint(circle(rx - 0.7, ry - 0.7, 1.4), withAlpha(WHITE, 0.75));
  }
});
function shieldSprite(name, top, bot) {
  make(name, 48, 56, (cv) => {
    const pts = [[6, 9], [42, 9], [42, 30], [24, 51], [6, 30]];
    outlined(cv, poly(pts), vgrad(top, bot, 56), 3.6);
    cv.paint(starShape(24, 24, 9, 3.8, 5), solid(PAL.goldTop));
    cv.paint(circle(24, 24, 2.5), withAlpha(WHITE, 0.7));
  });
}
shieldSprite('shield_blue', PAL.blueTop, PAL.blueBot);
shieldSprite('shield_red', PAL.redTop, PAL.redBot);
function bannerSprite(name, top, bot) {
  make(name, 56, 112, (cv) => {
    outlined(cv, capsule(12, 12, 12, 104, 3.5), solid(PAL.steelDark), 2.8);
    outlined(cv, poly([[15, 14], [52, 22], [15, 76]]), vgrad(top, bot, 112), 3.4);
    cv.paint(starShape(28, 36, 7, 3, 4), solid(PAL.goldTop));
    cv.paint(circle(12, 10, 3.6), solid(PAL.goldTop));
  });
}
bannerSprite('banner_blue', PAL.blueTop, PAL.blueBot);
bannerSprite('banner_red', PAL.redTop, PAL.redBot);
make('plank_long', 340, 28, (cv) => {
  outlined(cv, rrect(170, 14, 334, 22, 6), vgrad(PAL.woodTop, PAL.woodBot, 28), 3.4);
  cv.paint(rrect(170, 7, 300, 4.5, 2), withAlpha(WHITE, 0.3));
  for (const x of [34, 170, 306]) cv.paint(circle(x, 14, 4), solid(PAL.steelDark));
  cv.paint(capsule(70, 16, 140, 16, 1.5), withAlpha(PAL.woodDark, 0.6));
});
make('crate', 56, 48, (cv) => {
  outlined(cv, rrect(28, 24, 50, 42, 7), vgrad(PAL.woodTop, PAL.woodBot, 48), 3.4);
  cv.paint(capsule(10, 10, 46, 38, 2.4), solid(PAL.woodDark));
  cv.paint(capsule(10, 38, 46, 10, 2.4), solid(PAL.woodDark));
  for (const [x, y] of [[10, 10], [46, 10], [10, 38], [46, 38]]) cv.paint(circle(x, y, 2.8), solid(PAL.steelTop));
});

function roofSprite(name, top, bot) {
  make(name, 240, 108, (cv) => {
    const pts = [[14, 86], [120, 16], [226, 86]];
    outlined(cv, poly(pts), vgrad(top, bot, 108), 5);
    cv.paint(capsule(36, 76, 114, 26, 3.5), withAlpha(WHITE, 0.28));
    cv.paint(capsule(126, 26, 204, 76, 3.5), withAlpha(WHITE, 0.22));
    outlined(cv, rrect(120, 88, 214, 14, 5), solid(PAL.woodDark), 3);
    outlined(cv, circle(120, 18, 7), solid(PAL.goldTop), 2.5);
    cv.paint(circle(118, 16, 2.5), withAlpha(WHITE, 0.75));
  });
}
roofSprite('roof_blue', PAL.blueTop, PAL.blueDark);
roofSprite('roof_red', PAL.redTop, PAL.redDark);

// Corner towers: team-coloured masonry shaft, crenellations with steel corner plates, barred window & roof.
function towerSprite(name, top, bot, dark) {
  make(name, 200, 320, (cv) => {
    outlined(cv, rrect(100, 212, 138, 192, 10), vgrad(top, bot, 320), 5);
    for (const y of [160, 204, 248, 288]) {
      cv.paint(rrect(100, y, 124, 3.5, 1.5), withAlpha(dark, 0.55));
    }
    // Staggered brick joints on tower shaft
    for (const [bx, by0, by1] of [[70, 124, 160], [128, 160, 204], [74, 204, 248], [124, 248, 288]]) {
      cv.paint(capsule(bx, by0, bx, by1, 1.6), withAlpha(dark, 0.45));
    }
    // Battlement merlons + riveted steel corner armor plates (Reference 1)
    for (const x of [48, 100, 152]) {
      outlined(cv, rrect(x, 108, 32, 26, 4), vgrad(top, bot, 320), 3.6);
    }
    outlined(cv, rrect(44, 122, 32, 28, 5), vgrad(PAL.steelTop, PAL.steelBot, 320), 3);
    outlined(cv, rrect(156, 122, 32, 28, 5), vgrad(PAL.steelTop, PAL.steelBot, 320), 3);
    for (const rx of [36, 52, 148, 164]) {
      cv.paint(circle(rx, 114, 2.5), solid(PAL.steelDark));
      cv.paint(circle(rx, 130, 2.5), solid(PAL.steelDark));
    }
    outlined(cv, poly([[18, 104], [100, 16], [182, 104]]), vgrad(top, dark, 320), 5);
    cv.paint(capsule(52, 90, 96, 36, 3.5), withAlpha(WHITE, 0.25));
    outlined(cv, circle(100, 16, 7.5), solid(PAL.goldTop), 2.5);
    outlined(cv, circle(100, 208, 26), solid(PAL.steelDark), 4.5);
    cv.paint(circle(100, 208, 20), solid(hex('#261810')));
    cv.paint(capsule(100, 188, 100, 228, 2.2), solid(PAL.woodDark));
    cv.paint(capsule(80, 208, 120, 208, 2.2), solid(PAL.woodDark));
    outlined(cv, rrect(100, 300, 154, 18, 5), vgrad(PAL.woodTop, PAL.woodBot, 320), 3.5);
  });
}
towerSprite('tower_blue', MATS.blue[0], MATS.blue[1], MATS.blue[2]);
towerSprite('tower_red', MATS.red[0], MATS.red[1], MATS.red[2]);

// Distant castle silhouette for the arena backdrop. Tinted per biome at runtime.
make('bg_castle', 640, 300, (cv) => {
  const c = withAlpha(WHITE, 0.9);
  cv.paint(rrect(320, 205, 190, 170, 10), c);
  cv.paint(rrect(180, 220, 74, 140, 8), c);
  cv.paint(rrect(460, 220, 74, 140, 8), c);
  cv.paint(poly([[128, 152], [180, 88], [232, 152]]), c);
  cv.paint(poly([[268, 138], [320, 52], [372, 138]]), c);
  cv.paint(poly([[408, 152], [460, 88], [512, 152]]), c);
  for (let i = 0; i < 6; i++) cv.paint(rrect(242 + i * 28, 112, 16, 26, 2), c);
  cv.paint(rrect(180, 148, 74, 10, 2), c);
  cv.paint(rrect(460, 148, 74, 10, 2), c);
  cv.paint(capsule(320, 40, 320, 16, 2), c);
  cv.paint(poly([[322, 18], [352, 26], [322, 38]]), c);
});

// ---------------------------------------------------------------- chunk lab
// 16x16 seamless tiles. Intact tiles have no black outline so a wall reads as
// one mass; chipped tiles get a thick dark bite contour and a crack.
function chunkTile(name, colors, mat) {
  make(name + '_intact', 16, 16, (cv) => {
    cv.paint(rrect(8, 8, 16, 16, 2), vgrad(colors[0], colors[1], 16));
    cv.paint(rrect(8, 2, 14, 2, 1), withAlpha(WHITE, 0.24));
    cv.paint(rrect(8, 14.5, 14, 1, 1), withAlpha(colors[2], 0.42));
    cv.paint(rrect(14.5, 8, 1, 13, 1), withAlpha(colors[2], 0.28));
    if (mat === 'wood') {
      for (const y of [5, 9, 13]) cv.paint(rrect(8, y, 13, 0.8, 0.5), withAlpha(colors[2], 0.32));
      cv.paint(circle(5, 11, 1.2), withAlpha(colors[2], 0.4));
    } else if (mat === 'stone') {
      for (const [x, y, r] of [[4, 5, 0.8], [11, 7, 1.0], [6, 12, 0.7], [13, 12, 0.8]]) {
        cv.paint(circle(x, y, r), withAlpha(colors[2], 0.3));
      }
    } else {
      cv.paint(capsule(3, 13, 13, 3, 0.9), withAlpha(WHITE, 0.14));
      cv.paint(circle(3.5, 3.5, 1.1), withAlpha(colors[2], 0.5));
      cv.paint(circle(12.5, 12.5, 1.1), withAlpha(colors[2], 0.5));
    }
  });

  const bite = [[1, 1], [9, 1], [11, 4], [8, 7], [14, 9], [15, 15], [1, 15]];
  make(name + '_chipped', 16, 16, (cv) => {
    outlined(cv, poly(bite), vgrad(colors[0], colors[1], 16), 2);
    cv.paint(capsule(4, 4, 7, 10, 0.8), withAlpha(hex('#121826'), 0.6));
    cv.paint(capsule(7, 10, 5, 14, 0.7), withAlpha(hex('#121826'), 0.6));
  });

  make(name + '_broken', 16, 16, (cv) => {
    for (const [x, y, s] of [[5, 8, 5], [11, 6, 4], [8, 12, 4]]) {
      const pts = [];
      for (let i = 0; i < 4; i++) {
        const a = i * Math.PI / 2 + 0.5;
        pts.push([x + Math.cos(a) * s / 2, y + Math.sin(a) * s / 2]);
      }
      outlined(cv, poly(pts), vgrad(colors[0], colors[1], 16), 1.2);
    }
  });
}
for (const mat of ['wood', 'stone', 'steel']) chunkTile('chunk_' + mat, MATS[mat], mat);

// Solid floating island for the lab. The tower modules sit on the grass line.
make('chunk_island', 560, 280, (cv) => {
  const rock = poly([[30, 70], [60, 55], [110, 50], [170, 62], [230, 48], [300, 60], [370, 50],
    [430, 62], [490, 52], [530, 72], [540, 120], [510, 170], [470, 210], [420, 245],
    [360, 270], [300, 275], [240, 268], [180, 248], [130, 225], [85, 195], [50, 155], [28, 115]]);
  outlined(cv, rock, vgrad(PAL.stoneBot, PAL.stoneDark, 280), 3);
  const grass = poly([[26, 72], [60, 52], [110, 46], [170, 58], [230, 44], [300, 56], [370, 46],
    [430, 58], [490, 48], [534, 70], [530, 95], [500, 88], [460, 100], [420, 90], [370, 102],
    [300, 92], [230, 104], [170, 94], [110, 102], [60, 94], [32, 100]]);
  outlined(cv, grass, vgrad(PAL.grass, PAL.grassDark, 280), 3);
  for (const [x, y, h] of [[80, 50, 12], [150, 56, 10], [260, 52, 14], [340, 50, 11], [450, 56, 13]]) {
    cv.paint(capsule(x, y, x + 3, y - h, 1.2), solid(PAL.grassDark));
  }
  cv.paint(capsule(140, 120, 180, 200, 2), withAlpha(PAL.stoneDark, 0.55));
  cv.paint(capsule(320, 120, 300, 210, 2), withAlpha(PAL.stoneDark, 0.55));
  cv.paint(capsule(420, 150, 450, 220, 1.6), withAlpha(PAL.stoneDark, 0.5));
  for (const [x, y1, y2] of [[120, 250, 280], [220, 265, 300], [300, 272, 310], [380, 260, 300], [450, 235, 285]]) {
    cv.paint(capsule(x, y1, x + 8, y2, 2.2), solid(PAL.woodDark));
  }
  for (const [x, y, s] of [[80, 230, 18], [160, 255, 12], [400, 240, 16], [480, 205, 10]]) {
    outlined(cv, poly([[x, y - s], [x + s * 0.55, y], [x, y + s], [x - s * 0.55, y]]),
      vgrad(PAL.cyan, PAL.cyanDark, 280), 1.8);
  }
});

make('chunk_crystal', 40, 60, (cv) => {
  cv.paint(circle(20, 30, 20), withAlpha(PAL.cyan, 0.18));
  const pts = [[20, 2], [38, 20], [31, 48], [9, 48], [2, 20]];
  outlined(cv, poly(pts), vgrad(PAL.cyan, PAL.cyanDark, 60), 2.5);
  cv.paint(poly([[20, 6], [32, 22], [27, 44], [13, 44], [8, 22]]), withAlpha(WHITE, 0.2));
  cv.paint(capsule(20, 8, 20, 42, 1), withAlpha(WHITE, 0.4));
  cv.paint(capsule(10, 22, 20, 34, 1), withAlpha(WHITE, 0.3));
});
make('chunk_crystal_broken', 24, 30, (cv) => {
  outlined(cv, poly([[4, 26], [2, 12], [10, 4], [18, 14], [16, 28]]),
    vgrad(PAL.cyan, PAL.cyanDark, 30), 2);
});
// ---------------------------------------------------------------- output
fs.mkdirSync(ART, { recursive: true });
fs.mkdirSync(path.dirname(SHEET), { recursive: true });

for (const s of sprites) {
  savePNG(path.join(ART, `${s.name}.png`), s.w, s.h, s.cv.toRGBA());
}

// atlas
const atlasLines = ['images {'];
for (const s of sprites) {
  atlasLines.push(`  image: "/main/assets/art/${s.name}.png"`);
  atlasLines.push('  sprite_trim_mode: SPRITE_TRIM_MODE_OFF');
  atlasLines.push('}');
  atlasLines.push('images {');
}
atlasLines.pop();
atlasLines.push('margin: 2');
atlasLines.push('extrude_borders: 2');
fs.writeFileSync(ATLAS, atlasLines.join('\n') + '\n');

// source sizes for Lua (sprite "size" is not readable right after play_flipbook)
const sizeLines = ['-- generated by tools/gen_sprites.js - do not edit by hand', 'return {'];
for (const s of sprites) {
  sizeLines.push(`\t["${s.name}"] = { ${s.w}, ${s.h} },`);
}
sizeLines.push('}');
fs.writeFileSync(path.join(ROOT, 'lua_modules', 'art_sizes.lua'), sizeLines.join('\n') + '\n');

// contact sheet
const SHEET_W = 1600;
const pad = 14;
let x = pad, y = pad, rowH = 0, maxY = 0;
const placed = [];
for (const s of sprites) {
  const k = Math.min(1, (SHEET_W - pad * 2) / s.w, 240 / s.h);
  const w = Math.max(1, Math.round(s.w * k));
  const h = Math.max(1, Math.round(s.h * k));
  if (x + w + pad > SHEET_W) { x = pad; y += rowH + pad; rowH = 0; }
  placed.push({ s, x, y, w, h });
  x += w + pad;
  rowH = Math.max(rowH, h);
  maxY = Math.max(maxY, y + h);
}
const SHEET_H = maxY + pad;
const sheet = new Canvas(SHEET_W, SHEET_H);
for (let yy = 0; yy < SHEET_H; yy++) {
  for (let xx = 0; xx < SHEET_W; xx++) {
    const checker = (Math.floor(xx / 24) + Math.floor(yy / 24)) % 2 === 0;
    sheet.blend(xx, yy, checker ? 0.12 : 0.15, checker ? 0.15 : 0.19, checker ? 0.22 : 0.27, 1);
  }
}
for (const p of placed) {
  for (let yy = 0; yy < p.h; yy++) {
    for (let xx = 0; xx < p.w; xx++) {
      const sx = Math.min(p.s.w - 1, Math.floor(xx / p.w * p.s.w));
      const sy = Math.min(p.s.h - 1, Math.floor(yy / p.h * p.s.h));
      const i = (sy * p.s.w + sx) * 4;
      const a = p.s.cv.px[i + 3];
      if (a > 0.01) {
        sheet.blend(p.x + xx, p.y + yy, p.s.cv.px[i], p.s.cv.px[i + 1], p.s.cv.px[i + 2], a);
      }
    }
  }
}
savePNG(SHEET, SHEET_W, SHEET_H, sheet.toRGBA());

// ---------------------------------------------------------------- app icon
// 512x512 PWA/favicon tile: gold star inside a ring on a dark navy squircle.
{
  const S = 512;
  const cv = new Canvas(S, S);
  cv.paint(rrect(S / 2, S / 2, S, S, 108), vgrad(hex('#23305A'), hex('#0A0F1E'), S));
  cv.paint(rrect(S / 2, S / 2, 464, 464, 92), withAlpha(PAL.goldBot, 0.95));
  cv.paint(rrect(S / 2, S / 2, 448, 448, 84), vgrad(hex('#17203A'), hex('#0B1120'), S));
  cv.paint(ring(S / 2, 248, 168, 22), withAlpha(PAL.goldBot, 0.9));
  cv.paint(ring(S / 2, 248, 168, 10), withAlpha(PAL.goldTop, 0.85));
  const star = starShape(S / 2, 250, 138, 58, 5);
  cv.paint(offsetShape(star, 12), solid(OUTLINE));
  cv.paint(star, vgrad(PAL.goldTop, PAL.goldBot, 420));
  cv.paint(starShape(S / 2, 244, 96, 40, 5), withAlpha(WHITE, 0.16));
  for (const [x, y, r] of [[118, 132, 7], [398, 122, 5], [414, 372, 8], [104, 356, 5]]) {
    cv.paint(circle(x, y, r), withAlpha(PAL.goldTop, 0.85));
  }
  const iconPath = path.join(ROOT, 'main', 'assets', 'icon.png');
  // The release icon is produced by tools/gen_brand.ps1 from a real capture;
  // only write this procedural fallback when the icon is missing.
  if (!fs.existsSync(iconPath)) savePNG(iconPath, S, S, cv.toRGBA());
}

console.log(`sprites: ${sprites.length}`);
console.log(`output:  ${ART}`);
console.log(`atlas:   ${ATLAS}`);
console.log(`sheet:   ${SHEET}`);



