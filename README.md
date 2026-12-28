# Boom Bastion

Turn-based artillery between flying islands. You build a shelter out of blocks, put a crew of
animals in it and shell the island across. Win by knocking out the crew or by breaking the
crystal that keeps the enemy island in the air.

**Engine:** Defold 1.14, Lua, 3D models seen from the side, no Box2D
**Target:** HTML5: Yandex Games and other portals through Playgama Bridge, plus a Poki build
**Screen:** landscape, 1920x1080 GUI units; phones in portrait see "turn your phone"
**Languages:** ru, en, tr, es, pt, de

## The game

- **Battle.** Pull back and let go; tap in flight for the trick of the shell. A fighter rests one
  turn after a shot. Wind, rings (x2, x3, fire, giant), gifts on balloons. From round 11 a storm breaks both crystals.
  Hits charge the salvo: the whole crew shoots at once. Towers that lose their footing collapse,
  whoever falls off the island is gone.
- **Shelter.** A grid of 6 to 8 columns and 8 rows. Wood, stone, steel, rubber and seven devices
  (medbay, cannon, workshop, dome, banner, powder, magnet). Weight is limited by the crystal.
  Hanging blocks are red; the "wizard" builds a sound shelter from what is owned.
- **Crew.** 18 beasts in 4 rarities, each with its own shell and trick; cards, 10 levels.
- **Modes.** 60 levels in 6 skies with bosses and stars; raids with leagues and a weekly table;
  a daily expedition of 7 battles with perks; two players on one screen.
- **Money.** Gold (upgrades), gems (chests), 6 purchases, rewarded videos (gold x3, one more
  chance, free cards). Ads between battles only. Chances are shown before a chest is opened.

## Layout

```text
game.project
app/                main.script (orchestrator, the only place that may call go.*), GUI, render script, packs
src/sim/            rules without the engine: islands, shells, collapse, AI, random numbers
src/data/           crew, blocks, layouts, levels, economy, themes, texts (lang/), generated tables (gen/)
src/meta/           save, crew, shelter, battles, shop, tasks, prizes
src/game/           a battle on the screen, the workshop, lessons
src/view/           camera, islands, beasts, sky and clouds, effects
src/ui/             GUI toolkit, pages, windows, battle HUD
src/platform/       portals, sound, languages
art/                models (.glb from Blender), materials, icons, sounds
webres/web/         page templates, Playgama Bridge settings
store/sky/          covers, icon, screenshots and texts for the portals
tools/sky/          everything below
```

## Build and check

Tools live next to the repository in `../_tools` (LuaJIT, Blender 5.2); Bob and Java come from Defold.

```sh
python tools/sky/build.py bridge|poki [--debug|--bench] [--stage=name] [--zip]   # -> dist/web/…
luajit tools/sky/test_battle.lua      # rules of the battle
luajit tools/sky/test_meta.lua        # save, prices, chests, tasks, raids, broken saves
luajit tools/sky/check_lang.lua       # all languages have the same keys
luajit tools/sky/check_lua.lua        # syntax and undefined names
node tools/sky/play.js <bundle> <out> [scenario …]    # the game in a hidden browser (debug or bench build)
luajit tools/sky/balance.lua [seed] [skill] [battles a day] [days]    # a virtual player
python tools/sky/tune.py [rounds] [players]           # evens out the levels -> src/data/gen/ladder.lua
python tools/sky/gen_portal.py        # products and achievements for Playgama Bridge
```

`--debug` and `--bench` keep the console commands of the tests (`window.__cmd`), a plain build has none.

## Generated files: change the script, not the result

| What | Script |
| --- | --- |
| beasts, their portraits | `tools/sky/blender/crew.py`, `build_crew.py`, `portraits.py` |
| islands, blocks, far islands, clouds | `tools/sky/blender/world.py`, `isles.py`, `clouds.py`, `build_world.py` |
| buttons, icons, logo | `tools/sky/gen_ui.js`, `tools/sky/blender/icons.py` |
| effects, materials, objects | `gen_fx.py`, `materials.py`, `objects.py` |
| sounds | `tools/sky/build_audio.py`, sources in `art/audio/CREDITS.md` (all CC0) |
| store pictures | `tools/sky/blender/build_cover.py`, `tools/sky/gen_store.js` |

## Balance

Enemies show a level that only grows along the map (`levels.shown`); the real strength is
`levels.strength`, tuned by virtual players. First-try wins fall from about 85-90 % in the first
sky to 60-65 % in the last. A player with 14 battles a day finishes the map in about a week, with
6 battles a day in two and a half. These are simulated numbers: compare them with real analytics.

## The old game

`main/`, `gui/`, `lua_modules/`, `input/`, `references/`, `store/` (except `store/sky`), `wasm-web/`,
`RELEASE_PLAN.md` and the scripts right in `tools/` belong to the 2D game "Bastion Blast" and are not
part of the build any more.
