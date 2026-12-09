# Agent Guidelines & Behavior — Bastion Blast

## Bug investigation rules
- Do not perform extensive broad codebase scans on vague bug reports.
- If the bug context or error trace is missing, ask the user for console logs or the entry-point file first before reading multiple unrelated files.
- Restrict file exploration to directly relevant modules only.

## Project facts
- Engine: Defold 1.14, Lua, `shared_state = 1`, design resolution 1280x720.
- No external game dependencies. Do not add any without an explicit decision.
- The old Worms-like prototype was stripped in M0; `git show c1d495c` has it if something is needed.
- Art: `node tools/gen_sprites.js` (procedural PNGs -> main/assets/art, atlas, lua_modules/art_sizes.lua); release `icon.png` and `splash.png` come from `tools/gen_brand.ps1`. Never hand-edit generated art.
- Build: `powershell -File tools/build.ps1` -> `bundle/web` (debug ~5.2 MB); `-Variant release` -> ~4.7 MB. Both run `tools/patch_bundle.js` (icon, OFL, favicon, meta, layout, Poki loader).
- Package: `powershell -File tools/package.ps1` -> `dist/BastionBlast-web.zip` (~2.7 MB).
- Store pack: `powershell -File tools/store_capture.ps1` -> `store/` (screenshots, icon, static thumbnail, key art); `tools/gen_video.ps1` -> 1080×1080 animated thumbnail.
- Run: `powershell -File tools/serve.ps1` -> http://127.0.0.1:8080/.
- Headless check: `powershell -File tools/smoke.ps1` (Edge/Chrome, counts Lua/JS errors, saves screenshots to `captures/`); `-Poki` enables the mock bridge, `-Lang en` forces English, `fps:2000` measures rAF.
- Bob/JDK live in `C:\Program Files (x86)\Defold`.

## Code map
- `main/main.script` — orchestrator: match state machine, input routing, messages.
- `lua_modules/` — pure rules and data: constants, camera, i18n, audio, castle, segmented_wall, ballistics, ai, units_db, levels_db (campaign + endless generator), biomes_db, perks_db, progress (gold/meta/stars/best wave/settings), poki, battle.
- `lua_modules/chunk_destruction.lua` — pure 6×6 chunk carving, material falloff and integrity rules; `chunk_lab.lua` — isolated lab behind `bastion.lab=1` (solid island, room, monolith, crystal).
- `main/entities/sprite/` — one generic sprite entity. Bricks, projectiles, debris, gates and units are all scriptless sprites driven by battle.lua.
- `gui/hud/` — HUD nodes are created in code (no hand-edited .gui node trees beyond fonts/textures). GUI input `action.y` is bottom-left; `gui.pick_node` uses it as-is, never flip it.
- `tools/web/poki.js` — removed; Poki now goes through the official `extension-poki-sdk` (`game.project`) and `lua_modules/poki.lua`. `tools/smoke.ps1 -Poki` swaps the CDN script for a local `PokiSDK` mock and logs to `window.__pokiLog`.
- Everything tuning-related lives in `lua_modules/constants.lua` and `*_db.lua` files.

## Working rules
- One mechanic at a time; each milestone ends with a working build, a screenshot and a commit to `main`.
- Keep the build small (target 3-5 MB) and 60 FPS on budget mobile.
- Never edit `SKILL.md` or `references/`.
- Game first: short docs, no ceremony, no test suites that do not protect a real bug.

