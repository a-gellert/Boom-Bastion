#!/usr/bin/env node
// Обложки, иконка и снимки для витрины.
//   blender -b --factory-startup --python tools/sky/blender/build_cover.py   -> dist/store_raw/{wide,square,tall,icon}.png, бойцы без фона
//   node tools/sky/gen_store.js raw <сборка --bench>                         -> dist/store_raw/bg_*.png, бой без интерфейса
//   node tools/sky/gen_store.js covers                                       -> store/sky/cover_*, store/sky/icon_*.png
//   node tools/sky/gen_store.js screens <сборка --bench> [ru en …]           -> store/sky/screens/<язык>/*.jpg
const fs = require('fs'), os = require('os'), path = require('path');
const { spawnSync } = require('child_process');
const ROOT = path.resolve(__dirname, '..', '..');
const STORE = path.join(ROOT, 'store', 'sky'), RAW = path.join(ROOT, 'dist', 'store_raw');
const EDGE = ['C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Microsoft/Edge/Application/msedge.exe', 'C:/Program Files/Google/Chrome/Application/chrome.exe'].find(p => fs.existsSync(p));
const url = f => 'file:///' + path.resolve(f).replace(/\\/g, '/');

function render(html, w, h, out) {
  const page = path.join(RAW, '_page.html'), png = path.join(RAW, '_out.png');
  fs.writeFileSync(page, `<!doctype html><meta charset="utf-8"><style>*{margin:0;box-sizing:border-box}body{width:${w}px;height:${h}px;overflow:hidden;position:relative;background:#2f8fe8}img,.f,svg{position:absolute}.f{inset:0}</style>` + html);
  const prof = fs.mkdtempSync(path.join(os.tmpdir(), 'store_'));
  spawnSync(EDGE, ['--headless=new', '--disable-gpu', '--hide-scrollbars', '--allow-file-access-from-files', '--force-device-scale-factor=1', '--user-data-dir=' + prof, `--window-size=${w},${h + 100}`, '--screenshot=' + png, url(page)], { stdio: 'ignore', timeout: 60000 });
  fs.rmSync(prof, { recursive: true, force: true });
  spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', png, '-vf', `crop=${w}:${h}:0:0`, ...(out.endsWith('.jpg') ? ['-q:v', '2'] : []), out]);
  console.log(path.relative(ROOT, out), Math.round(fs.statSync(out).size / 1024) + ' КБ');
}

const rays = (n, a, color, at) => `repeating-conic-gradient(from 4deg at ${at},${color} 0 ${360 / n * a}deg,transparent ${360 / n * a}deg ${360 / n}deg)`;
const GRADE = 'saturate(1.14) contrast(1.05)';
// вспышка взрыва: звезда с неровными лучами
const boom = (x, y, r) => {
  const star = (R, q, c) => `<polygon fill="${c}" points="${Array.from({ length: 28 }, (_, i) => { const a = i * Math.PI / 14, d = i % 2 ? R * q : R * (0.78 + 0.22 * Math.sin(i * 7.3)); return `${(r + d * Math.cos(a)).toFixed(1)},${(r + d * Math.sin(a)).toFixed(1)}`; }).join(' ')}"/>`;
  return `<svg style="left:${x - r}px;top:${y - r}px;filter:drop-shadow(0 0 ${r * .25}px rgba(255,190,60,.8))" width="${2 * r}" height="${2 * r}">${star(r * .98, .52, '#ff7a1a')}${star(r * .74, .55, '#ffd52e')}${star(r * .46, .6, '#ffffff')}</svg>`;
};
const LOGO = url(path.join(ROOT, 'art/ui/ui/logo.png'));
const COVERS = [ // имя, размер, исходник, точка кадра, ширина логотипа и его верх, вспышка: x, y, радиус в долях ширины
  ['cover_1920x1080.jpg', 1920, 1080, 'wide', '50% 50%', .47, .015, [.515, .56, .06]],
  ['cover_800x470.png', 800, 470, 'wide', '50% 60%', .47, .01, [.515, .56, .06]],
  ['cover_800x800.png', 800, 800, 'square', '50% 50%', .80, .01, [.5, .47, .09]],
  ['cover_1080x1920.jpg', 1080, 1920, 'tall', '50% 50%', .94, .04, [.5, .44, .12]],
];
function covers() {
  for (const [name, w, h, src, at, lw, top, b] of COVERS) render(`
    <img src="${url(path.join(RAW, `bg_${src}.png`))}" style="inset:0;width:100%;height:100%;object-fit:cover;object-position:${at};filter:saturate(1.1) blur(${w * .0009}px)">
    <div class="f" style="background:radial-gradient(ellipse at 50% 52%,rgba(255,255,255,.18) 0,transparent 45%),linear-gradient(rgba(40,120,235,.26),transparent 38%)"></div>
    ${boom(b[0] * w, b[1] * h, b[2] * w)}
    <img src="${url(path.join(RAW, src + '.png'))}" style="inset:0;width:100%;height:100%;object-fit:cover;object-position:${at};filter:${GRADE} drop-shadow(0 ${h * .006}px ${h * .014}px rgba(6,24,80,.55))">
    <div class="f" style="background:radial-gradient(ellipse at 50% 50%,transparent 66%,rgba(8,24,90,.40))"></div>
    <img src="${LOGO}" style="left:50%;top:${top * 100}%;width:${lw * 100}%;transform:translateX(-50%);filter:drop-shadow(0 ${h * .008}px ${h * .012}px rgba(6,20,70,.5))">`, w, h, path.join(STORE, name));
  for (const s of [512, 1024]) render(`<div style="position:absolute;width:1024px;height:1024px;transform:scale(${s / 1024});transform-origin:0 0"><div class="f" style="background:radial-gradient(circle at 50% 46%,#c8f6ff 0,#4cc4ff 34%,#1f7be8 72%,#1650b8 100%)"></div><div class="f" style="background:${rays(16, .5, 'rgba(255,255,255,.26)', '50% 46%')}"></div>
    ${boom(850, 230, 150)}
    <img src="${url(path.join(RAW, 'icon.png'))}" style="left:-2%;top:0;width:104%;filter:${GRADE} drop-shadow(0 16px 22px rgba(6,24,90,.55))"></div>`, s, s, path.join(STORE, `icon_${s}.png`));
}

// ---------------------------------------------------------------- кадры из игры
const G = 'window.__game';
const lua = s => `js:(window.__cmd=window.__cmd||[]).push(\`${s.replace(/\n\s*/g, ' ')}\`)`;
const first = ['ready', `until:${G}&&${G}.ready&&${G}.mine,30`, 'wait:0.4'];
// бой: чертежи и небо по номерам уровней, свои и чужие бойцы
const battle = (a, z, place, me, foe, o = {}) => [lua(`popup(nil) fight.auto=false P.data.settings.auto=false local A,Z=levels.get(${a}),levels.get(${z})
  local function cr(q,keys) local l,i={},0 for k in keys:gmatch("%a+") do i=i+1 local h=q.crew[i] if h then l[#l+1]={key=k,level=${o.lv || 5},c=h.c,r=h.r,k=1,katk=1} end end return l end
  start({mode="map",n=30,place="${place}",seed=${o.seed || 5},sides={{w=A.w,rows=A.rows,levels={all=4},k=1,y=0},{w=Z.w,rows=Z.rows,levels={all=4},k=${o.k || 1},y=${o.up || 0.4}}},crews={cr(A,"${me}"),cr(Z,"${foe}")},sky=${o.sky || '{}'},wind=${o.wind || 0},first=1,skill=0.5,far=${o.far || 1.6},goals={"alive","fast9"},gap=${o.gap || 11},look1="${o.look || 'i_meadow'}"})`), 'wait:0.8', `until:${G}.mine&&!${G}.curtain,20`, 'wait:0.6'];
function shoot(bundle, out, size, flags, lang, steps) {
  fs.rmSync(out, { recursive: true, force: true });
  const r = spawnSync(process.execPath, [path.join(__dirname, 'web_smoke.js'), bundle, out, '--size=' + size, '--gpu=1', '--platform=1', '--lang=' + lang, ...flags, '--steps=' + [...first, ...steps].join(';')], { encoding: 'utf8', maxBuffer: 1 << 26 });
  const bad = (r.stdout + r.stderr).split('\n').filter(l => /\[lua-err\]|\[js-err\]|\[fail\]|unknown/.test(l));
  if (r.status !== 0 || bad.length) { console.error(bad.join('\n') || r.stderr); process.exitCode = 1; }
  return fs.existsSync(out) ? fs.readdirSync(out).filter(f => f.endsWith('.png') && !f.startsWith('fail')) : [];
}
function raw(bundle) {
  const T = [['wide', '1920x1080', '-12.6,12.6,-4.4,9.4', 8], ['square', '1200x1200', '-9.5,9.5,-7,12', 5], ['tall', '1080x1920', '-8,8,-11,17', 3.4]];
  for (const [name, size, frame, gap] of T) {
    const dir = path.join(RAW, '_' + name);
    const f = shoot(bundle, dir, size, [], 'en', [lua('app.photo=true'), ...battle(34, 38, 'meadow', 'penguin owl fox mole', 'turtle rabbit ram frog', { gap }), lua(`fight.view=function() end aimv.hide() aimv.ring(0,0,0,nil,false) aimv.ring=function() end cam.frame(${frame},nil,true)`), 'wait:0.5', 'shot:bg']);
    if (f[0]) { fs.copyFileSync(path.join(dir, f[0]), path.join(RAW, `bg_${name}.png`)); console.log('bg_' + name); }
    fs.rmSync(dir, { recursive: true, force: true });
  }
}

const RICH = [lua(`for i,h in ipairs(H.list) do if h.rarity<4 or h.key=="cat" or h.key=="dragon" then P.data.lv[h.key]=h.rarity==1 and 7 or h.rarity==2 and 6 or h.rarity==3 and 5 or 3 end P.data.cards[h.key]=(i*13)%40+3 end
  P.data.map=44 P.data.wins=61 P.data.battles=90 P.data.gold=12400 P.data.gems=640 P.data.cups=860 P.data.best=860 P.data.crystal=7 P.data.tips.build=1 P.data.tips.salvo=true P.data.noads=true P.data.bought={starter=true,legend=true}
  for i=1,44 do P.data.stars[tostring(i)]=i%4==0 and 3 or 7 end P.data.own.wood=20 P.data.own.stone=26 P.data.own.steel=18 P.data.own.rubber=6 P.data.own.medbay=1 P.data.own.turret=1 P.data.own.dome=1
  P.data.week.points=214 P.data.login.n=5 pr.ach_new() changed(true) menu("home") popup(nil)`), 'wait:1.4', lua('cmd.page("build")'), 'wait:1', lua('cmd.build_tool("wizard")'), 'wait:0.8', lua('work.save() cmd.build_leave()'), 'wait:0.8'];
// стреляет автобой, кадр снимается, как только посыпались блоки
const hit = n => [lua('fight.auto=true'), `until:${G}.broke>=${n},25`, 'wait:0.12'];
const SHOTS = {
  pc: ['1920x1080', [], [
    ...battle(34, 30, 'meadow', 'cat walrus fox penguin', 'hedgehog raccoon bear owl', { sky: '{{t="ring",kind="x3",x=0,y=6.6,r=1.05}}' }), 'aim:300,-40', 'wait:0.4', 'shot:1_aim', 'free',
    ...battle(33, 36, 'ember', 'walrus cat bear fox', 'turtle mole fox raccoon', { look: 'i_ember', seed: 8, k: 0.35 }), lua('fight.B.rage[1]=100'), ...hit(3), 'shot:2_salvo',
    ...battle(39, 38, 'glow', 'dragon ram rabbit cat', 'octopus bat frog turtle', { look: 'i_glow', seed: 3, k: 0.35 }), ...hit(1), 'shot:3_glow',
    lua('popup(nil) menu("home")'), 'wait:1.2', lua('popup(nil) cmd.page("build")'), 'wait:1.6', 'shot:4_build', lua('cmd.build_leave()'), 'wait:0.6',
    lua('popup(nil) menu("crew")'), 'wait:1.2', lua('popup(nil)'), 'wait:0.4', 'shot:5_crew']],
  phone: ['960x540', ['--touch=1', '--dpr=2'], [
    ...battle(33, 37, 'frost', 'penguin cat owl walrus', 'bear rabbit ram hen', { look: 'i_frost', sky: '{{t="ring",kind="fire",x=0,y=6.4,r=1.05}}' }), 'aim:170,-40', 'wait:0.4', 'shot:1_aim', 'free',
    ...battle(36, 39, 'storm', 'cat dragon turtle bat', 'octopus ram raccoon rabbit', { look: 'i_storm', seed: 6, k: 0.35 }), ...hit(1), 'shot:2_storm',
    lua('popup(nil) menu("home")'), 'wait:1.2', lua('popup(nil)'), 'wait:0.6', 'shot:3_home',
    lua('cmd.popup("hero","dragon")'), 'wait:1.4', 'shot:4_hero']],
};
function screens(bundle, langs) {
  for (const lang of langs) {
    const dir = path.join(STORE, 'screens', lang);
    fs.rmSync(dir, { recursive: true, force: true });
    fs.mkdirSync(dir, { recursive: true });
    for (const [kind, [size, flags, steps]] of Object.entries(SHOTS)) {
      const tmp = path.join(RAW, `${lang}_${kind}`);
      for (const f of shoot(bundle, tmp, size, flags, lang, [...RICH, ...steps])) spawnSync('ffmpeg', ['-y', '-loglevel', 'error', '-i', path.join(tmp, f), '-q:v', '2', path.join(dir, `${kind}${f.replace(/_\d+x\d+\.png$/, '.jpg')}`)]);
      fs.rmSync(tmp, { recursive: true, force: true });
    }
    console.log(lang, fs.readdirSync(dir).length + ' снимков');
  }
}

fs.mkdirSync(RAW, { recursive: true });
fs.mkdirSync(STORE, { recursive: true });
const [, , what, ...rest] = process.argv;
if (what === 'covers') covers();
else if (what === 'raw' && rest[0]) raw(path.resolve(rest[0]));
else if (what === 'screens' && rest[0]) screens(path.resolve(rest[0]), rest.length > 1 ? rest.slice(1) : ['ru', 'en', 'tr', 'es', 'pt', 'de']);
else { console.error('raw <сборка> | covers | screens <сборка> [языки]'); process.exit(2); }
