# builds the 64x64 item icon from a picture of the sprayer
param(
  [string]$Source = (Join-Path (Split-Path -Parent $PSScriptRoot) "graphics\agrisprayer-item-source.jpg"),
  [int]$WorkSize = 512,
  [int]$OutSize = 64,
  [double]$Margin = 0.09,
  [int]$Tolerance = 42,
  [double]$Gain = 1.30,
  [int]$Lift = 18,
  [switch]$KeepBackground
)

# Builds graphics/agrisprayer.png, the 64x64 in-game item icon, from a single
# picture of the sprayer.
#
#   ./tools/make-item-icon.ps1                      # uses the default source path
#   ./tools/make-item-icon.ps1 -Source "C:\x\gun.png"
#   ./tools/make-item-icon.ps1 -Tolerance 70        # stubborn background
#   ./tools/make-item-icon.ps1 -KeepBackground      # already a square plate
#
# What it does, in order:
#   1. If the source has an alpha channel, that is the cut-out.
#      Otherwise flood fill the flat background in from the border, so only the
#      background connected to the edge is removed and grey metal inside the gun
#      survives.
#   2. Crop to the object's bounding box, square it up and add a small margin,
#      so the icon is centred and consistently framed whatever the source crop.
#   3. Despeckle, downscale to OutSize with a high quality resample, unsharp mask.
#
# A painted render needs this framing pass: pasting it in at an arbitrary crop is
# what makes a 64px icon look like a smudge.

$ErrorActionPreference = "Stop"
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$out = Join-Path $root "graphics\agrisprayer.png"

if (-not (Test-Path $Source)) { throw "source image not found: $Source" }

function Get-WorkCopy($path, [int]$size) {
  $src = [System.Drawing.Image]::FromFile($path)
  $long = [Math]::Max($src.Width, $src.Height)
  $scale = [Math]::Min(1.0, $size / $long)
  $w = [Math]::Max(1, [int]($src.Width * $scale))
  $h = [Math]::Max(1, [int]($src.Height * $scale))
  $bmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
  $g.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
  $g.DrawImage($src, 0, 0, $w, $h)
  $g.Dispose(); $src.Dispose()
  return $bmp
}

function Remove-FlatBackground($bmp, [int]$tolerance) {
  $w = $bmp.Width; $h = $bmp.Height
  $corners = @($bmp.GetPixel(0, 0), $bmp.GetPixel($w - 1, 0), $bmp.GetPixel(0, $h - 1), $bmp.GetPixel($w - 1, $h - 1))
  $sr = 0.0; $sg = 0.0; $sb = 0.0
  foreach ($c in $corners) { $sr += $c.R; $sg += $c.G; $sb += $c.B }
  $sr /= 4; $sg /= 4; $sb /= 4

  $visited = New-Object 'bool[]' ($w * $h)
  $stack = New-Object 'System.Collections.Generic.Stack[int]'
  for ($x = 0; $x -lt $w; $x++) { $stack.Push($x); $stack.Push(($h - 1) * $w + $x) }
  for ($y = 0; $y -lt $h; $y++) { $stack.Push($y * $w); $stack.Push($y * $w + $w - 1) }

  while ($stack.Count -gt 0) {
    $i = $stack.Pop()
    if ($visited[$i]) { continue }
    $visited[$i] = $true
    $x = $i % $w
    $y = [int][Math]::Floor($i / $w)
    $c = $bmp.GetPixel($x, $y)
    $d = [Math]::Abs($c.R - $sr) + [Math]::Abs($c.G - $sg) + [Math]::Abs($c.B - $sb)
    if ($d -gt $tolerance) { continue }
    $bmp.SetPixel($x, $y, [System.Drawing.Color]::FromArgb(0, 0, 0, 0))
    if ($x -gt 0) { $stack.Push($i - 1) }
    if ($x -lt $w - 1) { $stack.Push($i + 1) }
    if ($y -gt 0) { $stack.Push($i - $w) }
    if ($y -lt $h - 1) { $stack.Push($i + $w) }
  }
}

function Remove-Specks($bmp, [int]$passes = 2, [int]$minNeighbours = 3) {  $w = $bmp.Width; $h = $bmp.Height
  for ($pass = 0; $pass -lt $passes; $pass++) {
    $clear = New-Object System.Collections.Generic.List[int]
    for ($y = 1; $y -lt $h - 1; $y++) {
      for ($x = 1; $x -lt $w - 1; $x++) {
        if ($bmp.GetPixel($x, $y).A -eq 0) { continue }
        $n = 0
        for ($yy = $y - 1; $yy -le $y + 1; $yy++) {
          for ($xx = $x - 1; $xx -le $x + 1; $xx++) {
            if ($xx -eq $x -and $yy -eq $y) { continue }
            if ($bmp.GetPixel($xx, $yy).A -gt 0) { $n++ }
          }
        }
        if ($n -lt $minNeighbours) { $clear.Add($y * $w + $x) }
      }
    }
    foreach ($i in $clear) {
      $bmp.SetPixel($i % $w, [int][Math]::Floor($i / $w), [System.Drawing.Color]::FromArgb(0, 0, 0, 0))
    }
  }
}

# A green screen leaves a green fringe on every edge pixel. Clamping G to the
# larger of R and B removes the spill without touching the brass (R > G) or the
# neutral gunmetal.
function Remove-GreenSpill($bmp, [double]$allowance = 1.06) {
  for ($y = 0; $y -lt $bmp.Height; $y++) {
    for ($x = 0; $x -lt $bmp.Width; $x++) {
      $c = $bmp.GetPixel($x, $y)
      if ($c.A -eq 0) { continue }
      $limit = [int][Math]::Min(255, [Math]::Max($c.R, $c.B) * $allowance)
      if ($c.G -gt $limit) {
        $bmp.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($c.A, $c.R, $limit, $c.B))
      }
    }
  }
}

# Keep only the biggest opaque blob. Green-screen renders often come with a
# watermark or a stray sparkle in a corner; if it survives the key it drags the
# bounding box out and the gun ends up small in the icon.
function Keep-LargestComponent($bmp) {
  $w = $bmp.Width; $h = $bmp.Height
  $visited = New-Object 'bool[]' ($w * $h)
  $best = New-Object System.Collections.Generic.List[int]
  for ($i = 0; $i -lt ($w * $h); $i++) {
    if ($visited[$i]) { continue }
    $x = $i % $w
    $y = [int][Math]::Floor($i / $w)
    if ($bmp.GetPixel($x, $y).A -eq 0) { $visited[$i] = $true; continue }
    $component = New-Object System.Collections.Generic.List[int]
    $stack = New-Object System.Collections.Generic.Stack[int]
    $stack.Push($i)
    while ($stack.Count -gt 0) {
      $j = $stack.Pop()
      if ($visited[$j]) { continue }
      $visited[$j] = $true
      $jx = $j % $w
      $jy = [int][Math]::Floor($j / $w)
      if ($bmp.GetPixel($jx, $jy).A -eq 0) { continue }
      $component.Add($j)
      if ($jx -gt 0) { $stack.Push($j - 1) }
      if ($jx -lt $w - 1) { $stack.Push($j + 1) }
      if ($jy -gt 0) { $stack.Push($j - $w) }
      if ($jy -lt $h - 1) { $stack.Push($j + $w) }
    }
    if ($component.Count -gt $best.Count) { $best = $component }
  }
  $keep = New-Object 'bool[]' ($w * $h)
  foreach ($j in $best) { $keep[$j] = $true }
  for ($i = 0; $i -lt ($w * $h); $i++) {
    if (-not $keep[$i]) {
      $bmp.SetPixel($i % $w, [int][Math]::Floor($i / $w), [System.Drawing.Color]::FromArgb(0, 0, 0, 0))
    }
  }
}
function Get-Bounds($bmp) {
  $w = $bmp.Width; $h = $bmp.Height
  $minX = $w; $minY = $h; $maxX = -1; $maxY = -1
  for ($y = 0; $y -lt $h; $y++) {
    for ($x = 0; $x -lt $w; $x++) {
      if ($bmp.GetPixel($x, $y).A -lt 8) { continue }
      if ($x -lt $minX) { $minX = $x }
      if ($x -gt $maxX) { $maxX = $x }
      if ($y -lt $minY) { $minY = $y }
      if ($y -gt $maxY) { $maxY = $y }
    }
  }
  if ($maxX -lt 0) { throw "everything was keyed out; lower -Tolerance" }
  return @($minX, $minY, ($maxX - $minX + 1), ($maxY - $minY + 1))
}

function Get-Sharpened($bmp, [double]$amount) {
  $w = $bmp.Width; $h = $bmp.Height
  $outBmp = New-Object System.Drawing.Bitmap($w, $h, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
  for ($y = 0; $y -lt $h; $y++) {
    for ($x = 0; $x -lt $w; $x++) {
      $c = $bmp.GetPixel($x, $y)
      if ($c.A -eq 0) { continue }
      $sr = 0.0; $sg = 0.0; $sb = 0.0; $n = 0
      for ($yy = [Math]::Max(0, $y - 1); $yy -le [Math]::Min($h - 1, $y + 1); $yy++) {
        for ($xx = [Math]::Max(0, $x - 1); $xx -le [Math]::Min($w - 1, $x + 1); $xx++) {
          $p = $bmp.GetPixel($xx, $yy)
          if ($p.A -eq 0) { continue }
          $sr += $p.R; $sg += $p.G; $sb += $p.B; $n++
        }
      }
      if ($n -eq 0) { continue }
      $sr /= $n; $sg /= $n; $sb /= $n
      $r = [int][Math]::Min(255, [Math]::Max(0, $c.R + ($c.R - $sr) * $amount))
      $gg = [int][Math]::Min(255, [Math]::Max(0, $c.G + ($c.G - $sg) * $amount))
      $b = [int][Math]::Min(255, [Math]::Max(0, $c.B + ($c.B - $sb) * $amount))
      $outBmp.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($c.A, $r, $gg, $b))
    }
  }
  return $outBmp
}

# --- 1. cut out ---------------------------------------------------------------

$work = Get-WorkCopy $Source $WorkSize
if (-not $KeepBackground) {
  # Decide on the SOURCE, not the resampled copy: bicubic scaling feathers the
  # border and makes an opaque image look like it has an alpha channel.
  $probe = New-Object System.Drawing.Bitmap($Source)
  $pw = $probe.Width
  $ph = $probe.Height
  $edgePoints = @(
    @(0, 0), @(($pw - 1), 0), @(0, ($ph - 1)), @(($pw - 1), ($ph - 1)),
    @([int]($pw / 2), 0), @([int]($pw / 2), ($ph - 1))
  )
  $hasAlpha = $false
  foreach ($pt in $edgePoints) {
    if ($probe.GetPixel($pt[0], $pt[1]).A -lt 200) { $hasAlpha = $true }
  }
  $probe.Dispose()

  if (-not $hasAlpha) { Remove-FlatBackground $work $Tolerance }
  Remove-Specks $work 2 3
  Keep-LargestComponent $work
  Remove-GreenSpill $work
}

# --- 2. frame -----------------------------------------------------------------

$bounds = Get-Bounds $work
$bx = $bounds[0]; $by = $bounds[1]; $bw = $bounds[2]; $bh = $bounds[3]
$side = [int]([Math]::Max($bw, $bh) * (1 + 2 * $Margin))
$cx = $bx + $bw / 2
$cy = $by + $bh / 2
$sx = [int]($cx - $side / 2)
$sy = [int]($cy - $side / 2)

$square = New-Object System.Drawing.Bitmap($side, $side, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$sq = [System.Drawing.Graphics]::FromImage($square)
$sq.Clear([System.Drawing.Color]::FromArgb(0, 0, 0, 0))
$sq.DrawImage($work,
  (New-Object System.Drawing.Rectangle(0, 0, $side, $side)),
  (New-Object System.Drawing.Rectangle($sx, $sy, $side, $side)),
  [System.Drawing.GraphicsUnit]::Pixel)
$sq.Dispose(); $work.Dispose()

# --- 3. downscale and polish --------------------------------------------------

$icon = New-Object System.Drawing.Bitmap($OutSize, $OutSize, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$ig = [System.Drawing.Graphics]::FromImage($icon)
$ig.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$ig.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::HighQuality
$ig.CompositingQuality = [System.Drawing.Drawing2D.CompositingQuality]::HighQuality
$ig.DrawImage($square, (New-Object System.Drawing.Rectangle(0, 0, $OutSize, $OutSize)))
$ig.Dispose(); $square.Dispose()

$icon = Get-Sharpened $icon 0.55

# the render is lit for a large display; lift it so it still reads at 1x next to
# vanilla icons in the inventory
for ($y = 0; $y -lt $OutSize; $y++) {
  for ($x = 0; $x -lt $OutSize; $x++) {
    $px = $icon.GetPixel($x, $y)
    if ($px.A -eq 0) { continue }
    $r = [int][Math]::Min(255, $px.R * $Gain + $Lift)
    $gg = [int][Math]::Min(255, $px.G * $Gain + $Lift)
    $b = [int][Math]::Min(255, $px.B * $Gain + $Lift)
    $icon.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($px.A, $r, $gg, $b))
  }
}

$icon.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$icon.Dispose()

Write-Output "wrote $out (${OutSize}x${OutSize}) from $Source"
Write-Output "object box: $bx,$by ${bw}x${bh} -> square ${side}px"







