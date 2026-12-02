# Rebuild the store pack end-to-end: English headless captures -> store/.
#
#   powershell -ExecutionPolicy Bypass -File tools/store_capture.ps1
#
# Needs a debug build (chapters/win/HUD/reset keys are debug-only).

$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path

$steps = "wait:5.5;shot:01_battle;key:F10;wait:1.0;shot:02_perks;click:370,380;wait:1.2;" +
    ("key:F8;" * 9) + "wait:1.0;shot:03_frost;" +
    ("key:F8;" * 19) + "wait:1.0;shot:04_night_boss;" +
    "js:location.reload();wait:9;key:R;wait:0.6;key:P;wait:2.5;drag:640,400,520,500;wait:2.2;shot:05_hotseat;" +
    "js:location.reload();wait:9;key:R;wait:0.6;key:5;wait:0.8;" + ("key:F8;" * 4) + "wait:1.0;shot:06_endless_boss;" +
    "js:location.reload();wait:9;key:R;wait:0.6;key:F10;wait:0.9;click:370,380;wait:1.0;click:1224,34;wait:0.4;click:640,335;wait:0.5;shot:07_meta;" +
    "js:location.reload();wait:9;key:R;wait:0.6;click:1224,34;wait:0.4;click:640,265;wait:0.5;shot:08_levels;" +
    "js:location.reload();wait:9;key:R;wait:0.6;click:1224,34;wait:0.4;click:640,610;wait:0.5;shot:09_credits;" +
    "js:location.reload();wait:9;key:R;wait:0.6;" + ("key:F8;" * 29) + "wait:2.2;key:H;wait:0.5;shot:clean_night;" +
    "key:F9;wait:0.08;key:F9;wait:0.08;key:F9;wait:0.08;shot:thumb_action"

& (Join-Path $PSScriptRoot "smoke.ps1") -Lang en -Steps $steps -Out "captures\store"
if ($LASTEXITCODE -ne 0) { throw "store capture smoke failed" }

& (Join-Path $PSScriptRoot "gen_store.ps1")
if ($LASTEXITCODE -ne 0) { throw "store composition failed" }
