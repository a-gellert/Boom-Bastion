# Agent Guidelines & Behavior — Boom Bastion

## Bug investigation rules
- Do not perform extensive broad codebase scans on vague bug reports.
- If the bug context or error trace is missing, ask the user for console logs or the entry-point file first before reading multiple unrelated files.
- Restrict file exploration to directly relevant modules only.

## Project facts
- The game is Boom Bastion (3D islands): `app/`, `src/`, `art/`, `webres/`, `tools/sky/`. See `README.md`.
- The 2D game "Bastion Blast" (`main/`, `gui/`, `lua_modules/`, `input/`, the scripts right in `tools/`) is not built any more.
- Engine: Defold 1.14, Lua, `shared_state = 1`. No external game dependencies.
- Only `app/main.script` may call `go.*`; the GUI script sends commands with `app.send(cmd, a, b)`.
- `require` only with a literal string, otherwise the module is not in the build.
- Rules (`src/sim`, `src/meta`) must run in plain LuaJIT: the tests and the balance depend on it.
- Generated files (`art/models`, `src/data/gen`, `art/ui`) are made by scripts in `tools/sky`: change the script.
- After changes: `check_lua.lua`, `check_lang.lua`, `test_battle.lua`, `test_meta.lua`, then `play.js` on a debug build.
- After changes to crew, blocks, prices or levels: `tune.py`, then `test_battle.lua`.

## Working rules
- One mechanic at a time; each milestone ends with a working build, a screenshot and a commit to `main`.
- Keep the start under about 15 MB and 60 FPS on budget mobile.
- Never edit `SKILL.md` or `references/`.
- Game first: short docs, no ceremony, no test suites that do not protect a real bug.

