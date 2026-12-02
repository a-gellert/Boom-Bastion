# Bastion Blast - brand assets from a real clean gameplay capture.
# Produces a full-bleed 1024x1024 store thumbnail and a 512x512 app icon.
#
#   powershell -ExecutionPolicy Bypass -File tools/gen_brand.ps1
#   powershell ... -Source captures\store\clean_night_1280x720.png

param(
    [string]$Source = "captures\store\clean_night_1280x720.png",
    [string]$ThumbSource = "",
    [string]$Out = "store",
    [string]$Icon = "main\assets\icon.png",
    [string]$Splash = "main\assets\splash.png"
)

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$root = (Resolve-Path (Join-Path $PSScriptRoot "..")).Path
function Resolve-OutPath([string]$p) {
    if ([System.IO.Path]::IsPathRooted($p)) { return $p }
    return (Join-Path $root $p)
}
$srcPath = Resolve-OutPath $Source
if (-not (Test-Path $srcPath)) { throw "Missing brand source: $srcPath" }
$outDir = Resolve-OutPath $Out
New-Item -ItemType Directory -Force -Path $outDir | Out-Null
$iconPath = Resolve-OutPath $Icon
New-Item -ItemType Directory -Force -Path (Split-Path $iconPath) | Out-Null
$splashPath = Resolve-OutPath $Splash
New-Item -ItemType Directory -Force -Path (Split-Path $splashPath) | Out-Null

$src = [System.Drawing.Image]::FromFile($srcPath)
$thumbPath = if ($ThumbSource -ne "") { Resolve-OutPath $ThumbSource } else { $srcPath }
if (-not (Test-Path $thumbPath)) { throw "Missing thumbnail source: $thumbPath" }
$thumbSrc = if ($thumbPath -eq $srcPath) { $src } else { [System.Drawing.Image]::FromFile($thumbPath) }
$W = $thumbSrc.Width
$H = $thumbSrc.Height
if ($W -lt 640 -or $H -lt 360) { throw "Thumbnail source must be at least 640x360" }

# ---------------------------------------------------------------- thumbnail
# 16:9 gameplay in the middle of a 1:1 tile, with a blurred, darkened copy of
# the same scene filling the rest. No text, no border, no empty margins.
$smallSide = 64
$small = [System.Drawing.Bitmap]::new($smallSide, $smallSide)
$sg = [System.Drawing.Graphics]::FromImage($small)
$sg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$coverScale = [Math]::Max($smallSide / $W, $smallSide / $H)
$cw = [int]($W * $coverScale)
$ch = [int]($H * $coverScale)
$sg.DrawImage($thumbSrc, [int](($smallSide - $cw) / 2), [int](($smallSide - $ch) / 2), $cw, $ch)
$sg.Dispose()

$thumb = [System.Drawing.Bitmap]::new(1024, 1024)
$tg = [System.Drawing.Graphics]::FromImage($thumb)
$tg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$tg.DrawImage($small, 0, 0, 1024, 1024)
$wash = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(105, 5, 9, 20))
$tg.FillRectangle($wash, 0, 0, 1024, 1024)
$sceneH = [int](1024 * $H / $W)
$sceneY = [int]((1024 - $sceneH) / 2)
$tg.DrawImage($thumbSrc, 0, $sceneY, 1024, $sceneH)

# Soft vignette on the two seams so the gameplay tile melts into the backdrop.
$edge = [System.Drawing.Drawing2D.LinearGradientBrush]::new(
    [System.Drawing.Point]::new(0, $sceneY),
    [System.Drawing.Point]::new(0, $sceneY + 70),
    [System.Drawing.Color]::FromArgb(80, 5, 9, 20),
    [System.Drawing.Color]::FromArgb(0, 5, 9, 20)
)
$tg.FillRectangle($edge, 0, $sceneY, 1024, 70)
$edge.Dispose()
$edge2 = [System.Drawing.Drawing2D.LinearGradientBrush]::new(
    [System.Drawing.Point]::new(0, $sceneY + $sceneH - 70),
    [System.Drawing.Point]::new(0, $sceneY + $sceneH),
    [System.Drawing.Color]::FromArgb(0, 5, 9, 20),
    [System.Drawing.Color]::FromArgb(70, 5, 9, 20)
)
$tg.FillRectangle($edge2, 0, $sceneY + $sceneH - 70, 1024, 70)
$edge2.Dispose()
$tg.Dispose()
$thumb.Save((Join-Path $outDir "thumbnail_static.png"), [System.Drawing.Imaging.ImageFormat]::Png)

# ---------------------------------------------------------------- icon
# Full-bleed crop of the player's blue fort, so the tile still reads at 64 px.
$side = [Math]::Min($W, $H)
$iconBmp = [System.Drawing.Bitmap]::new(512, 512)
$ig = [System.Drawing.Graphics]::FromImage($iconBmp)
$ig.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$ig.DrawImage($src, [System.Drawing.Rectangle]::new(0, 0, 512, 512), [System.Drawing.Rectangle]::new(0, 0, $side, $side), [System.Drawing.GraphicsUnit]::Pixel)
$ig.Dispose()
$iconBmp.Save($iconPath, [System.Drawing.Imaging.ImageFormat]::Png)
$iconBmp.Save((Join-Path $outDir "icon.png"), [System.Drawing.Imaging.ImageFormat]::Png)

# ---------------------------------------------------------------- loading splash
# Replaces the engine logo in the HTML5 loader with the game's own title card.
$SW = 1024
$SH = 512
$splashBmp = [System.Drawing.Bitmap]::new($SW, $SH)
$sp = [System.Drawing.Graphics]::FromImage($splashBmp)
$sp.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
$sp.TextRenderingHint = [System.Drawing.Text.TextRenderingHint]::AntiAliasGridFit
$bg = [System.Drawing.Drawing2D.LinearGradientBrush]::new(
    [System.Drawing.Point]::new(0, 0),
    [System.Drawing.Point]::new(0, $SH),
    [System.Drawing.Color]::FromArgb(255, 0x16, 0x20, 0x3A),
    [System.Drawing.Color]::FromArgb(255, 0x07, 0x0B, 0x16)
)
$sp.FillRectangle($bg, 0, 0, $SW, $SH)
$bg.Dispose()
$ring = [System.Drawing.Pen]::new([System.Drawing.Color]::FromArgb(180, 0xF5, 0xBE, 0x42), 8)
$sp.DrawEllipse($ring, 432, 76, 160, 160)
$ring.Dispose()
$star = [System.Drawing.PointF[]]@(
    [System.Drawing.PointF]::new(512, 100),
    [System.Drawing.PointF]::new(536, 148),
    [System.Drawing.PointF]::new(588, 154),
    [System.Drawing.PointF]::new(550, 190),
    [System.Drawing.PointF]::new(560, 240),
    [System.Drawing.PointF]::new(512, 214),
    [System.Drawing.PointF]::new(464, 240),
    [System.Drawing.PointF]::new(474, 190),
    [System.Drawing.PointF]::new(436, 154),
    [System.Drawing.PointF]::new(488, 148)
)
$goldBrush = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(255, 0xF5, 0xBE, 0x42))
$sp.FillPolygon($goldBrush, $star)
$goldBrush.Dispose()

$fontPath = Join-Path $root "main\assets\fonts\Rubik-Black.ttf"
$fonts = [System.Drawing.Text.PrivateFontCollection]::new()
$fonts.AddFontFile($fontPath)
$family = $fonts.Families[0]
$center = [System.Drawing.StringFormat]::new()
$center.Alignment = [System.Drawing.StringAlignment]::Center
$center.LineAlignment = [System.Drawing.StringAlignment]::Center
$titleFont = [System.Drawing.Font]::new($family, 72, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$subFont = [System.Drawing.Font]::new($family, 24, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$gold = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(255, 0xFF, 0xCD, 0x4A))
$cream = [System.Drawing.SolidBrush]::new([System.Drawing.Color]::FromArgb(245, 0xF6, 0xE7, 0xC9))
$sp.DrawString("BASTION BLAST", $titleFont, $gold, [System.Drawing.RectangleF]::new(0, 290, $SW, 90), $center)
$sp.DrawString("PULL. RELEASE. COLLAPSE.", $subFont, $cream, [System.Drawing.RectangleF]::new(0, 380, $SW, 50), $center)
$sp.Dispose()
$splashBmp.Save($splashPath, [System.Drawing.Imaging.ImageFormat]::Png)
$splashBmp.Dispose()
$fonts.Dispose()

if ($thumbSrc -ne $src) { $thumbSrc.Dispose() }
$iconBmp.Dispose(); $thumb.Dispose(); $small.Dispose(); $src.Dispose()
Write-Host "BRAND OK  thumbnail_static.png (1024) + icon.png (512)"
