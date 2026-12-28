// Сценарии проверки игры в невидимом браузере (один за другим, снимки и ошибки каждого).
//   node tools/sky/play.js <папка сборки> <папка снимков> [имя сценария ...]      langs* — все языки
// Без имени идут все, кроме poki: он для сборки python tools/sky/build.py poki --bench.
// Нужна сборка с командами: python tools/sky/build.py bridge --debug или --bench.
const { spawnSync } = require('child_process');
const path = require('path');
const fs = require('fs');

const [bundle, out, ...only] = process.argv.slice(2);
if (!bundle || !out) { console.error('node tools/sky/play.js <bundle> <out> [scenario ...]'); process.exit(2); }

const G = 'window.__game';
const lua = s => `js:(window.__cmd=window.__cmd||[]).push(\`${s}\`)`;
const until = (cond, s = 20) => `until:${cond},${s}`;
const ex = s => `expect:${s}`;
const log = s => `expect:window.__log.indexOf('${s}')>=0`;
const GPU = '--gpu=1', FAKE = '--platform=1';
const WIDE = ['--size=1280x720', GPU, FAKE], PHONE = ['--size=844x390', '--touch=1', '--dpr=2', GPU, FAKE], TABLET = ['--size=1024x768', '--touch=1', GPU, FAKE];
const start = ['ready', until(`${G}&&${G}.ready`), 'wait:0.3'];
const open = until(`!${G}.curtain&&${G}.ready`);
const mine = until(`${G}.mine`, 16);
// в меню без обучения: n — пройдено уровней, more — что ещё поправить в профиле
const at = (n, more = '') => [until(`${G}.mine`, 20), lua(`P.data.map=${n} P.data.wins=${n} P.data.gold=9000 P.data.gems=500 P.data.tips.build=1 P.data.tips.salvo=true for _,h in ipairs(H.list) do if h.from<=${n} and h.rarity<4 then P.data.lv[h.key]=1 end end ${more} pr.ach_new() changed(true) menu("home") popup(nil)`), 'wait:0.8', open];
const fast = lua('if not fight.auto then cmd.auto() end fight.speed=2.5');
const win = [lua('cmd.battle_over(1)'), until(`${G}.popup=='result'`, 8), 'wait:2'];
const fight = c => [lua(c), 'wait:1.2', open, until(`${G}.screen=='battle'&&${G}.state=='play'`, 12), 'wait:0.4'];
const home = until(`${G}.screen=='menu'&&!${G}.curtain`, 12);
const SKIES = ['meadow', 'dunes', 'frost', 'ember', 'glow', 'storm'];

const S = {
  first: [PHONE, [...start, mine, ex(`${G}.screen=='battle'&&${G}.lesson=='pull'`), 'wait:0.8', 'shot:pull', 'shoot:70,20', 'wait:0.5', 'shot:fly', mine, 'wait:0.4', fast, until(`${G}.popup=='result'`, 60), 'wait:2', 'shot:win', 'tap:ok', 'wait:1', mine, ex(`${G}.map==1&&${G}.lesson=='who'`), 'wait:0.8', 'shot:who', fast, until(`${G}.popup=='result'`, 70), 'wait:1.5', 'tap:ok', home, 'wait:1.5', ex(`${G}.popup=='hero'&&${G}.crew==4`), 'shot:mole', 'tap:close', 'wait:0.8',
    ex(`${G}.popup=='level'`), 'tap:start', 'wait:1', mine, ex(`${G}.lesson=='heart'`), 'wait:0.8', 'shot:heart', ...win, 'tap:ok', home, 'wait:1', 'tap:tap', 'wait:1.4', 'shot:loot', lua('for _=1,12 do if app.popup=="loot" then cmd.loot_next() end end'), 'wait:1.8', 'shot:build', ex(`${G}.page=='build'&&${G}.lesson=='build_put'`)]],
  build: [WIDE, [...start, ...at(3, 'P.data.tips.build=0'), 'tap:build', 'wait:1.4', ex(`${G}.page=='build'&&${G}.weight==12`), 'shot:near', 'cell:1,2', 'wait:0.9', ex(`${G}.blocks==12&&!${G}.wrong`), 'cell:1,4', 'wait:0.9', ex(`${G}.blocks==13`), ex(`${G}.wrong&&${G}.lesson=='build_red'`), 'shot:red', 'tap:done', 'wait:0.6', ex(`${G}.popup=='ask'`), 'shot:ask', 'tap:yes', 'wait:1.4', ex(`${G}.page=='home'&&${G}.blocks==12`), 'shot:home',
    'tap:build', 'wait:1.2', 'js:window.__g=window.__game.gold', 'tap:buy_piece', 'wait:0.4', 'tap:raise_piece', 'wait:0.4', ex(`${G}.gold<window.__g`), 'tap:clear', 'wait:0.6', ex(`${G}.blocks==1`), 'tap:undo', 'wait:0.4', ex(`${G}.blocks==12`), 'tap:wizard', 'wait:0.8', ex(`!${G}.wrong&&${G}.blocks>12`), 'shot:wizard', 'tap:back', 'wait:0.6', ex(`${G}.popup=='ask'`), 'tap:yes', 'wait:0.8', ex(`${G}.page=='home'&&${G}.blocks==12`)]],
  auto: [WIDE, [...start, ...at(24, 'P.data.crystal=5 for k in pairs(P.data.lv) do P.data.lv[k]=5 end P.data.own.stone=30 P.data.own.steel=20'), ...fight('cmd.level(25)'), fast, 'wait:4', 'shot:fight', until(`${G}.popup=='result'||${G}.popup=='chance'`, 100), 'wait:1.5', 'shot:end']],
  chance: [WIDE, [...start, ...at(8), ...fight('cmd.level(9)'), lua('for _,u in ipairs(fight.B.units) do if u.team==1 and u.n>1 then u.alive=false u.hp=0 end end cmd.battle_over(2)'), until(`${G}.popup=='chance'`, 5), 'wait:0.6', 'shot:chance', 'tap:chance_yes', 'wait:1.8', log('rewarded:rewarded'), ex(`${G}.popup==''`), 'shot:back', lua('cmd.battle_over(2)'), until(`${G}.popup=='result'`, 6), 'wait:1.5', 'shot:lose', ex(`${G}.map==8`)]],
  money: [WIDE, [...start, ...at(9, 'P.data.battles=9'), ...fight('cmd.level(10)'), ...win, 'shot:win', 'js:window.__gold=window.__game.gold', 'tap:double', 'wait:1.8', ex(`${G}.gold>window.__gold`), log('rewarded:rewarded'), 'shot:x3', 'tap:ok', home, ex(`window.__log.indexOf('ad:interstitial')<0`), lua('portal.forget_ad() popup(nil)'), ...fight('cmd.level(5)'), ...win, 'tap:ok', home, 'wait:0.6', log('ad:interstitial'),
    'js:window.__log.length=0', lua('P.data.noads=true portal.forget_ad() portal.noads=true popup(nil)'), ...fight('cmd.level(5)'), ...win, 'tap:ok', home, 'wait:0.6', ex(`window.__log.indexOf('ad:interstitial')<0`)]],
  shop: [WIDE, [...start, ...at(10, 'P.data.battles=10'), 'tap:tab_shop', 'wait:0.8', 'shot:shop', 'js:window.__h=window.__game.crew,window.__m=window.__game.gems', 'tap:buy_starter', 'wait:1.4', ex(`${G}.crew==window.__h+1&&${G}.gems==window.__m+150`), 'shot:starter', lua('app.loot=nil popup(nil)'), 'wait:0.6', 'tap:buy_noads', 'wait:1.2', ex(`${G}.noads`), lua('app.loot=nil popup(nil) menu("shop")'), 'wait:0.8',
    'js:window.__payFail=1,window.__g=window.__game.gems', lua('cmd.iap("gems_s")'), 'wait:1', 'shot:cancel', ex(`${G}.gems==window.__g`), 'js:window.__payFail=0', lua('cmd.iap("gems_s")'), 'wait:1.2', ex(`${G}.gems==window.__g+150`), log('consume:gems_s')]],
  raids: [WIDE, [...start, ...at(12), 'tap:tab_raids', 'wait:0.8', 'shot:guest', 'tap:sign_in', 'wait:1.2', log('authorize'), 'shot:board', ...fight('cmd.raid(2)'), 'shot:raid', ...win, 'shot:result', 'tap:ok', home, 'wait:0.6', ex(`${G}.cups==25&&${G}.week>0`)]],
  trip: [WIDE, [...start, ...at(16), 'tap:trip', 'wait:0.8', 'shot:page', 'tap:trip_go', 'wait:1.5', open, until(`${G}.state=='play'`, 12), 'shot:battle', ...win, 'tap:ok', home, 'wait:1', ex(`${G}.popup=='perk'&&${G}.trip==1`), 'shot:perk', 'tap:perk1', 'wait:1', 'shot:next', ex(`${G}.page=='trip'&&${G}.popup==''`)]],
  crew: [PHONE, [...start, ...at(20, 'for k in pairs(P.data.lv) do P.data.cards[k]=40 end'), 'tap:tab_crew', 'wait:0.8', 'shot:list', lua('cmd.popup("hero","mole")'), 'wait:1', 'tap:upgrade', 'wait:0.6', 'tap:upgrade', 'wait:0.8', ex(`${G}.gold<9000`), 'shot:up', 'tap:to_crew', 'wait:0.8', 'shot:pick', lua('cmd.swap("owl")'), 'wait:0.8', 'shot:swapped']],
  tasks: [WIDE, [...start, ...at(20), lua('for _,q in ipairs(P.data.tasks.daily) do pr.did(q.key,q.n) end pr.did("win",30) menu("tasks") popup(nil)'), 'wait:0.8', 'shot:daily', 'js:window.__m=window.__game.gems', lua('for i=1,3 do pr.task_take(false,i) end changed() menu("tasks") popup(nil)'), 'wait:0.8', ex(`${G}.gems>window.__m`), 'shot:taken', lua('app.tab="awards" menu("tasks") popup(nil)'), 'wait:0.8', 'shot:awards', lua('popup("login")'), 'wait:0.6', 'shot:login', 'tap:ok', 'wait:1', 'shot:gift']],
  restore: [[...WIDE, '--owned=noads,gems_m'], [...start, 'wait:1', ex(`${G}.noads`), log('consume:gems_m'), `expect:window.__log.indexOf('consume:noads')<0`, ex(`${G}.gems>=20+550+100`)]],
  poki: [['--size=1280x720', GPU], [...start, mine, 'shoot:100', 'wait:0.5', log('poki:gameplayStart'), ...at(9, 'P.data.battles=9'), ...fight('cmd.level(5)'), ...win, 'tap:double', 'wait:1', log('poki:rewardedBreak'), 'tap:ok', home, lua('portal.forget_ad() popup(nil)'), ...fight('cmd.level(5)'), ...win, 'tap:ok', home, 'wait:0.6', log('poki:commercialBreak'), log('poki:gameplayStop'), lua('menu("shop") popup(nil)'), 'wait:0.6', 'shot:shop']],
  turn: [['--size=390x844', '--touch=1', '--dpr=2', GPU, FAKE], ['ready', 'wait:2', 'shot:turn', 'size:844,390', 'wait:1', mine, 'wait:0.5', 'shot:wide', 'shoot:70', 'hide', 'wait:1', 'show', 'wait:0.6', ex(`${G}.popup=='pause'`), 'shot:pause', 'tap:resume', 'wait:0.4', ex(`!${G}.paused`)]],
  keys: [WIDE, [...start, ...at(5), ...fight('cmd.level(3)'), mine, 'hold:ArrowLeft,0.4', 'hold:ArrowUp,0.3', 'wait:0.2', 'shot:aim', 'js:window.__turn=window.__game.turn', 'key:Space', until(`${G}.turn>window.__turn`, 16), 'key:Escape', 'wait:0.5', ex(`${G}.popup=='pause'`), 'shot:pause', 'key:Escape', 'wait:0.4', ex(`${G}.popup==''`)]],
  two: [TABLET, [...start, ...at(5), 'tap:duel', 'wait:1.5', open, mine, 'js:window.__team=window.__game.team', 'shot:one', 'shoot:120', until(`${G}.team!=window.__team&&${G}.mine`, 20), 'shot:other', 'shoot:120', until(`${G}.team==window.__team&&${G}.mine`, 20), ...win, 'shot:end']],
  skies: [WIDE, [...start, ...at(59, 'P.data.crystal=7'), ...SKIES.map((a, i) => [...fight(`cmd.level(${i * 10 + 10})`), fast, 'wait:4', `shot:${a}`]).flat()]],
  slow: [[...WIDE, '--slow=150'], [...start, ...at(5), 'shot:in']],
};
for (const l of ['ru', 'en', 'tr', 'es', 'pt', 'de']) {
  const pages = [['home', 'menu("home") popup(nil)'], ['map', 'cmd.page("map")'], ['crew', 'menu("crew") popup(nil)'], ['shop', 'menu("shop") popup(nil)'], ['raids', 'menu("raids") popup(nil)'], ['tasks', 'menu("tasks") popup(nil)'], ['awards', 'app.tab="awards" menu("tasks") popup(nil)'], ['trip', 'menu("trip") popup(nil)'], ['build', 'menu("home") popup(nil) cmd.page("build")'],
    ['hero', 'menu("crew") popup(nil) cmd.popup("hero","turtle")'], ['level', 'menu("home") cmd.popup("level",25)'], ['crystal', 'cmd.popup("crystal")'], ['settings', 'cmd.popup("settings")'], ['login', 'cmd.popup("login")'], ['about', 'cmd.popup("about",3)']];
  S['lang_' + l] = [[...PHONE, '--lang=' + l], [...start, ...at(24, 'P.data.crystal=4 P.data.cards.mole=1'), ...pages.map(([k, c]) => [lua(c), 'wait:0.8', 'shot:' + k]).flat(), lua('popup(nil)'), ...fight('cmd.level(25)'), 'shot:battle', ...win, 'shot:result', ex(`${G}.lang=='${l}'`)]];
}

let bad = 0;
const names = only.length ? Object.keys(S).filter(n => only.some(o => n === o || (o.endsWith('*') && n.startsWith(o.slice(0, -1))))) : Object.keys(S).filter(n => n !== 'poki'); // poki — только на сборке для Poki
for (const name of names) {
  const [flags, steps] = S[name];
  const dir = path.join(out, name);
  fs.rmSync(dir, { recursive: true, force: true });
  const t0 = Date.now();
  const r = spawnSync(process.execPath, [path.join(__dirname, 'web_smoke.js'), bundle, dir, ...flags, '--steps=' + steps.join(';')], { encoding: 'utf8', maxBuffer: 1 << 26 });
  const lines = (r.stdout + '\n' + r.stderr).split('\n').filter(l => /\[lua-err\]|\[js-err\]|\[fail\]|stack|^\s+\S+\.lua|\.script:|unknown|WARN/.test(l));
  const ok = r.status === 0 && !lines.some(l => /\[/.test(l));
  if (!ok) bad++;
  console.log(`${ok ? 'ok  ' : 'FAIL'} ${name} ${((Date.now() - t0) / 1000).toFixed(0)} с`);
  if (!ok) console.log(lines.slice(0, 14).map(l => '     ' + l.trim().slice(0, 400)).join('\n'));
}
console.log(bad ? `не прошло: ${bad}` : `все сценарии прошли: ${names.length}`);
process.exit(bad ? 1 : 0);
