# Bastion Blast - animated Poki thumbnail (1080x1080, 50 fps, 4-6 s).
# Records a short headless gameplay clip, composes it into a square with a blurred
# gameplay backdrop (matching the static thumbnail) and encodes H.264.
#
#   powershell -ExecutionPolicy Bypass -File tools/gen_video.ps1
#
# Needs a debug build (H hides the HUD, F9 triggers a blast) and ffmpeg on PATH
# or in the WinGet package folder.

param(
    [string]$Out = "store\thumbnail_animated.mp4",
    [string]$Frames = "captures\video_brand"
)

$ErrorActionPreference = "Stop"
$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
$outPath = Join-Path $root $Out
$framesDir = Join-Path $root $Frames
New-Item -ItemType Directory -Force -Path (Split-Path $outPath) | Out-Null
if (Test-Path $framesDir) { Remove-Item $framesDir -Recurse -Force }
New-Item -ItemType Directory -Force -Path $framesDir | Out-Null

$ff = (Get-Command ffmpeg -ErrorAction SilentlyContinue | Select-Object -First 1).Source
if (-not $ff) {
    $candidate = Get-ChildItem "$env:LOCALAPPDATA\Microsoft\WinGet\Packages" -Recurse -Filter ffmpeg.exe -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($candidate) { $ff = $candidate.FullName }
}
if (-not $ff) { throw "ffmpeg not found. Install: winget install Gyan.FFmpeg --source winget" }

$steps = "wait:6;key:H;startcast:thumb;wait:0.4;drag:640,400,540,480;wait:0.9;" +
    "key:F9;wait:0.7;key:F9;wait:0.7;key:F9;wait:1.5;stopcast"
& (Join-Path $PSScriptRoot "smoke.ps1") -Lang en -Steps $steps -Out $Frames
if ($LASTEXITCODE -ne 0) { throw "video capture failed" }

$first = Join-Path $framesDir "thumb_0000.jpg"
if (-not (Test-Path $first)) { throw "No screencast frames in $framesDir" }
$frameFiles = @(Get-ChildItem $framesDir -Filter "thumb_*.jpg" | Sort-Object Name)
$count = $frameFiles.Count
if ($count -lt 40) { throw "Too few video frames: $count" }
$span = ($frameFiles[-1].LastWriteTime - $frameFiles[0].LastWriteTime).TotalSeconds
# Headless screencast frames arrive slower than real time; compress the clip to the
# Poki 4-6 s window instead of stretching it to the wall-clock capture length.
$targetSeconds = 4.6
$fps = [Math]::Round($count / $targetSeconds, 2)
Write-Host "VIDEO frames=$count capture=$([Math]::Round($span,2))s target=${targetSeconds}s fps=$fps"

# 1080x1080: blurred cover backdrop + 16:9 gameplay in the middle, 50 fps output.
$filter = "[0:v]split=2[bg][fg];" +
    "[bg]scale=1080:1080:force_original_aspect_ratio=increase,crop=1080:1080,gblur=sigma=24,eq=brightness=-0.18[bg2];" +
    "[fg]scale=1080:608[fg2];" +
    "[bg2][fg2]overlay=0:236,fps=50,format=yuv420p[v]"

& $ff -y -hide_banner -loglevel error -framerate $fps -i (Join-Path $framesDir "thumb_%04d.jpg") `
    -filter_complex $filter -map "[v]" -c:v libx264 -preset slow -crf 20 `
    -movflags +faststart -an $outPath
if ($LASTEXITCODE -ne 0) { throw "ffmpeg failed" }

# Use the same scene for the static thumbnail, so hover/static match.
$static = Join-Path (Split-Path $outPath) "thumbnail_static.png"
& $ff -y -hide_banner -loglevel error -i $outPath -vf "select=eq(n\,120),scale=1024:1024" -frames:v 1 $static
if ($LASTEXITCODE -ne 0) { throw "static frame extraction failed" }

Write-Host "VIDEO OK  $Out  ($count frames) + thumbnail_static.png"
