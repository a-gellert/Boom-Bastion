# Bastion Blast

2D turn-based castle demolition for the browser. Pull back a slingshot, launch a fighter
through floating `x2` / `x3` gates, carve holes in segmented walls and drop whole floors on
the enemy garrison.

**Engine:** Defold 1.14 (Lua, no Box2D, no external game dependencies)
**Target:** HTML5 / WebGL — Poki (web-exclusive release); desktop and mobile web
**Design resolution:** 1280×720, landscape with a portrait rotate screen
**Languages:** EN, RU, PT, TR

## Status

| Milestone | What it is | State |
| --- | --- | --- |
| M0 | Cleanup + buildable skeleton | done |
| M1 | Procedural art pack + look-dev frame | done |
| M2 | Core battle: segmented walls, Pull & Release, gates, collapse | done |
| M3 | 8 units, 6 gates, AI, biomes, levels 1–10 | done |
| **M4** | 30 levels / 6 biomes, perks, gold + meta, Hotseat 2P | done |
| M5 | Sound settings, stars, Poki hooks, icon, 60 FPS, 4.55 MB release | done |
| M6 | Endless mode, final balance, store pack, 2.56 MB zip | done |
| **M7** | Release 1.0: save/resume, level select, Poki event order, responsive HUD, store brand | done |
| M8 | Live updates and extra content | planned |

## Features

- **30 battles across 6 biomes** (meadow, dunes, frost, caldera, sky, night), bosses every 5th.
- **Pull & Release** aiming with a rubber-band preview, dotted arc, power curve and aim zoom.
- **Segmented walls**: bricks crack, break off, lose their path to the foundation and fall;
  floors with too few bricks drop on the floor below and crush it.
- **Physics juice**: chunks with spin and bounces, shockwave rings, hit flashes, screen shake,
  hit stop, comic words, slow motion on the final kill.
- **8 fighters** with different projectiles, splash, pierce and ranges; 4 in the squad.
- **6 gate types**: x2, x3, fire, giant, pierce, speed — sometimes two per level.
- **Hazards**: central hill, hanging explosive barrels, crosswind.
- **12 roguelite perks** picked from three cards after each victory.
- **Gold + meta upgrades** (wall fortify, power, vitality) saved through `sys.save` / IndexedDB.
- **1–3 stars** per level from turn count, persisted with the save; stars add gold.
- **Save and resume**: the campaign restarts on the last entered level, with the current perk run.
- **Level select** in pause/result: 30 cells with stars and locks; replay any unlocked level to farm gold.
- **Endless mode** after the campaign: six biomes cycle, squads rotate, bosses every fifth wave,
  perks carry across waves and the best wave is saved; the unlock survives a reload.
- **Local Hotseat 2P** on one screen, with a `2P · P1/P2` badge and the same pull controls.
- **Pause panel** with RESUME, LEVELS, UPGRADES, SFX, MUSIC, LANGUAGE, 2P and CREDITS.
- **Poki SDK**: `gameLoadingFinished` on load, `gameplayStart` on first input, `gameplayStop` on
  every interruption, interstitials on return to gameplay, input/audio muted during ads.
- **Responsive web**: 16:9 fit, 1.5× DPI cap, dark letterbox, safe-area GUI and a portrait
  "rotate device" screen; adblock/incognito playable.
- **EN / RU / PT / TR** with a saved language choice and Poki language detection, 0 external
  dependencies, one atlas, ~5 MB debug / ~4.7 MB release.

## Build and run

```powershell
powershell -ExecutionPolicy Bypass -File tools/build.ps1              # debug
powershell -ExecutionPolicy Bypass -File tools/build.ps1 -Variant release
powershell -ExecutionPolicy Bypass -File tools/package.ps1            # dist/BastionBlast-web.zip
powershell -ExecutionPolicy Bypass -File tools/serve.ps1
```

Store pack: `powershell -File tools/store_capture.ps1` captures English game frames and
regenerates `store/` — 512 icon, nine 1280×720 screenshots, 1280×720 and 1920×1080 key art,
1024×1024 static thumbnail. `tools/gen_brand.ps1` composes the icon/thumbnail from a real
clean capture; `tools/gen_video.ps1` records and encodes the 1080×1080 / 50 fps animated
thumbnail (`store/thumbnail_animated.mp4`).

Open <http://127.0.0.1:8080/>.

Every build runs `tools/patch_bundle.js`: it copies the app icon and OFL license, then injects
favicon, theme, Open Graph tags, the dark responsive layout and the portrait rotate screen into
Defold's `index.html`. Poki itself comes from the official `extension-poki-sdk` dependency, whose
HTML5 template loads the SDK and reports `gameLoadingFinished`.

Headless smoke test (loads the build in Edge/Chrome, counts Lua/JS errors, saves screenshots):

```powershell
powershell -ExecutionPolicy Bypass -File tools/smoke.ps1 -Steps "wait:6;shot:boot;fps:2000"
powershell -ExecutionPolicy Bypass -File tools/smoke.ps1 -Poki -Steps "wait:4;key:F7;wait:1;shot:ad"
```

Chunk destruction lab (two-level 6×6 grid on a solid island):

```powershell
powershell -ExecutionPolicy Bypass -File tools/smoke.ps1 -Cfg "bastion.lab=1" -Steps "wait:8;shot:lab;click:720,282;wait:1;shot:mono"
```

Or set `bastion.lab = 1` under `[bastion]` in `game.project` and run `tools/serve.ps1`.
Click the room, monolith and crystal to carve chunks; the island stays solid.

Art is generated: `node tools/gen_sprites.js` writes the PNGs, `main/assets/game.atlas`,
`lua_modules/art_sizes.lua` and a contact sheet at `captures/art_sheet.png`.
The release icon and loading splash come from `tools/gen_brand.ps1` (a real capture),
not from the sprite sheet. Build output is `bundle/web`, captures go to `captures/` —
neither is committed.

## Controls

| Action | Input |
| --- | --- |
| Aim / fire | Press anywhere, pull back, release |
| Cancel shot | Right click or return into the dead zone |
| Select unit | click a unit button or `1`–`4` |
| Pause / resume | `Esc` or the pause button; RESUME in the pause panel |
| Levels / meta / sound / language | pause panel buttons |
| Endless | ENDLESS on the campaign-complete screen or in the level select |
| Hotseat 2P | `2 PLAYERS` in pause, then confirm; `2P · P1/P2` shows the active side |
| Debug (debug builds) | `5` endless, `F6` lose, `F7` ad, `F8` next level/wave, `F9` blast, `F10` win, `H` hide HUD, `R` reset save, `P` hotseat |

## Layout

```text
game.project                 no dependencies; 1280x720
main/
  main.collection            main + HUD + audio
  main.script                orchestrator and input routing
  game.render_script         world pass (orthographic) + GUI pass
  entities/sprite/           one generic scriptless sprite for everything
  assets/                    one atlas, fonts (Rubik, OFL), trimmed SFX
gui/hud/                     HUD, perks, meta, result created in code
lua_modules/
  battle.lua                 battle state machine, spawning, damage, juice
  castle.lua                 rooms, bricks, BFS support and collapse
  segmented_wall.lua         brick HP, damage states, blast carving
  ballistics.lua  ai.lua     flight, preview, bot solutions
  units_db.lua  levels_db.lua  biomes_db.lua  perks_db.lua
  progress.lua               gold, meta, stars, best wave, run perks, language, sys.save
  poki.lua                   Poki gameplay/ad events over extension-poki-sdk
  levels_db.lua              thirty campaign levels + endless generator
  constants.lua  camera_controller.lua  i18n.lua  audio.lua
input/game.input_binding     touch, Esc, units 1-4, debug keys
tools/                       build / serve / smoke / procedural art
  patch_bundle.js            icon, favicon, meta, layout, rotate screen
  web_smoke.js               headless browser checks; -Poki serves a local PokiSDK mock
  gen_brand.ps1              icon + 1024 square static thumbnail from a clean capture
  gen_video.ps1              screencast + ffmpeg 1080x1080 animated thumbnail
  gen_store.ps1              store screenshots + key art + brand
  package.ps1                release build + dist/BastionBlast-web.zip
store/                       icon, 9 screenshots, static/animated thumbnails, key art
references/                  target art sheets (not shipped)
```

## Rules for contributors

- Game first: no essays, no test suites for their own sake. Short decision records only.
- Every milestone ends with a working build, a screenshot and a commit to `main`.
- No new dependencies without an explicit decision: the target is a 3–5 MB web build.
- No `update()` scripts on bricks, projectiles or debris — one controller drives them.
