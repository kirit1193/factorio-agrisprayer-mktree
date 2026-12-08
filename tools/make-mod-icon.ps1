# builds thumbnail.png from the hero render
param(
  [string]$Source = "D:\Downloads\Gemini_Generated_Image_l5qfwel5qfwel5qf.png",
  [double]$FrameMargin = 0.08,
  [double]$Vignette = 0.22,
  [int]$Size = 144,
  [string]$Out
)

# Builds thumbnail.png, the mod icon, from the painted hero render.
#
# This script only produces the MOD icon. The item icon in inventories is a
# 64px Factorio-style icon and is built by tools/make-weapon-icon.ps1 - a painted
# render at 64px next to vanilla items turns to noise, so the two are separate.
#
#   ./tools/make-mod-icon.ps1
#   ./tools/make-mod-icon.ps1 -Source "D:\Downloads\other.png" -FrameMargin 0.05

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
if (-not $Out) { $Out = Join-Path $root "thumbnail.png" }
if (-not (Test-Path $Source)) { throw "hero render not found: $Source (pass -Source)" }

function Get-Scaled($src, [System.Drawing.Rectangle]$crop, [int]$outSize) {
  $bmp = New-Object System.Drawing.Bitmap($outSize, $outSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
  $g.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
  $g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, $outSize, $outSize)), $crop, [System.Drawing.GraphicsUnit]::Pixel)
  $g.Dispose()
  return $bmp
}

# A 2048px painting squeezed to 144px loses its edges; one 3x3 unsharp pass
# brings back the metal and the cage bars.
function Get-Sharpened($bmp, [double]$amount) {
  $w = $bmp.Width; $h = $bmp.Height
  $out = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  for ($y = 0; $y -lt $h; $y++) {
    for ($x = 0; $x -lt $w; $x++) {
      $c = $bmp.GetPixel($x, $y)
      $sr = 0.0; $sg = 0.0; $sb = 0.0; $n = 0
      for ($yy = [Math]::Max(0, $y - 1); $yy -le [Math]::Min($h - 1, $y + 1); $yy++) {
        for ($xx = [Math]::Max(0, $x - 1); $xx -le [Math]::Min($w - 1, $x + 1); $xx++) {
          $p = $bmp.GetPixel($xx, $yy)
          $sr += $p.R; $sg += $p.G; $sb += $p.B; $n++
        }
      }
      $sr /= $n; $sg /= $n; $sb /= $n
      $r = [int][Math]::Min(255, [Math]::Max(0, $c.R + ($c.R - $sr) * $amount))
      $gg = [int][Math]::Min(255, [Math]::Max(0, $c.G + ($c.G - $sg) * $amount))
      $b = [int][Math]::Min(255, [Math]::Max(0, $c.B + ($c.B - $sb) * $amount))
      $out.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, $r, $gg, $b))
    }
  }
  return $out
}

$src = [System.Drawing.Image]::FromFile($Source)
$w = $src.Width
$h = $src.Height
$m = [int]([Math]::Min($w, $h) * $FrameMargin)

$thumb = Get-Scaled $src (New-Object System.Drawing.Rectangle($m, $m, ($w - 2 * $m), ($h - 2 * $m))) $Size
$thumb = Get-Sharpened $thumb 0.45

# a light vignette keeps the studio plate from looking like a flat placeholder
for ($y = 0; $y -lt $Size; $y++) {
  for ($x = 0; $x -lt $Size; $x++) {
    $dx = ($x - $Size / 2) / ($Size * 0.6)
    $dy = ($y - $Size / 2) / ($Size * 0.6)
    $d = [Math]::Sqrt($dx * $dx + $dy * $dy)
    if ($d -le 0.55) { continue }
    $a = $Vignette * (($d - 0.55) / 0.85)
    if ($a -le 0) { continue }
    $c = $thumb.GetPixel($x, $y)
    $r = [int]($c.R * (1 - $a)); $gg = [int]($c.G * (1 - $a)); $b = [int]($c.B * (1 - $a))
    $thumb.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(255, $r, $gg, $b))
  }
}

$out = $Out
$thumb.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$thumb.Dispose()
$src.Dispose()
Write-Output "wrote $out"


