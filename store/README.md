# Bastion Blast — store pack

Generated from the real game build, not mockups.

| File | Size | Use |
| --- | --- | --- |
| `icon.png` | 512×512 | store icon / PWA |
| `thumbnail_static.png` | 1024×1024 | Poki static thumbnail (full-bleed, no text/border) |
| `thumbnail_animated.mp4` | 1080×1080, 50 fps, 4.6 s | Poki animated thumbnail |
| `cover_1920x1080.png` | 1920×1080 | key art, trailer thumbnail |
| `cover_1280x720.png` | 1280×720 | store card, social post |
| `screenshots/01_battle.png` | 1280×720 | first battle |
| `screenshots/02_perks.png` | 1280×720 | perk pick after a win |
| `screenshots/03_frost.png` | 1280×720 | frost biome |
| `screenshots/04_night_boss.png` | 1280×720 | night boss |
| `screenshots/05_hotseat.png` | 1280×720 | Hotseat 2P with the 2P · P1 badge |
| `screenshots/06_endless_boss.png` | 1280×720 | endless wave 5 boss |
| `screenshots/07_meta.png` | 1280×720 | meta upgrades |
| `screenshots/08_levels.png` | 1280×720 | level select |
| `screenshots/09_credits.png` | 1280×720 | credits + OFL font notice |

## Regenerate

```powershell
powershell -ExecutionPolicy Bypass -File tools/store_capture.ps1
powershell -ExecutionPolicy Bypass -File tools/gen_video.ps1
```

`store_capture.ps1` captures English screenshots at 1280×720 (debug build: `H` hides the HUD,
`R` resets the save, `P` starts Hotseat), then calls `gen_store.ps1` for the icon, static
thumbnail, screenshots and key art. `gen_video.ps1` records the 1080×1080 animated preview and
replaces `thumbnail_static.png` with a matching frame from the same scene.

The static and animated thumbnails are full-bleed squares, text-free, with gameplay centered
(the 16:9 scene sits on a blurred/darkened copy of itself). Screenshots are in-game, 1280×720,
English UI.
