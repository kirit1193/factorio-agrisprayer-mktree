# builds graphics/agrisprayer.png from the vanilla flamethrower icon
Add-Type -AssemblyName System.Drawing

# graphics/agrisprayer.png - the in-game weapon icon.
#
# The vanilla flamethrower icon, themed: gunmetal darkened, canister changed
# from orange to the mod's biocide green. Same silhouette and lighting as the
# vanilla icon, so it reads as Factorio hardware next to other items.

$root = Split-Path -Parent $PSScriptRoot
$source = "E:\SteamLibrary\steamapps\common\Factorio\data\base\graphics\icons\flamethrower.png"
$outDir = Join-Path $root "graphics"
$out = Join-Path $outDir "agrisprayer.png"
if (-not (Test-Path $source)) { throw "vanilla icon not found: $source" }

$Hue = 95.0            # lime sampled from the mod icon's glass tank (#48B000)
$SaturationFloor = 0.22
$MetalGain = 0.74      # darker gunmetal
$MetalTint = 0.06      # a touch of green in the shadows, so the metal sits in the same light

function ConvertTo-Hsl([System.Drawing.Color]$c) {
  $r = $c.R / 255.0; $g = $c.G / 255.0; $b = $c.B / 255.0
  $max = [Math]::Max($r, [Math]::Max($g, $b))
  $min = [Math]::Min($r, [Math]::Min($g, $b))
  $l = ($max + $min) / 2
  if ($max -eq $min) { return @(0.0, 0.0, $l) }
  $d = $max - $min
  if ($l -gt 0.5) { $s = $d / (2 - $max - $min) } else { $s = $d / ($max + $min) }
  if ($max -eq $r) { $h = (($g - $b) / $d + 6) % 6 }
  elseif ($max -eq $g) { $h = (($b - $r) / $d) + 2 }
  else { $h = (($r - $g) / $d) + 4 }
  return @(($h * 60), $s, $l)
}

function ConvertFrom-Hsl([double]$h, [double]$s, [double]$l) {
  $c = (1 - [Math]::Abs(2 * $l - 1)) * $s
  $x = $c * (1 - [Math]::Abs((($h / 60) % 2) - 1))
  $m = $l - $c / 2
  if ($h -lt 60) { $r = $c; $g = $x; $b = 0 }
  elseif ($h -lt 120) { $r = $x; $g = $c; $b = 0 }
  elseif ($h -lt 180) { $r = 0; $g = $c; $b = $x }
  elseif ($h -lt 240) { $r = 0; $g = $x; $b = $c }
  elseif ($h -lt 300) { $r = $x; $g = 0; $b = $c }
  else { $r = $c; $g = 0; $b = $x }
  return @(
    [int][Math]::Min(255, [Math]::Max(0, ($r + $m) * 255)),
    [int][Math]::Min(255, [Math]::Max(0, ($g + $m) * 255)),
    [int][Math]::Min(255, [Math]::Max(0, ($b + $m) * 255))
  )
}

$size = 64
$src = [System.Drawing.Image]::FromFile($source)
$bmp = New-Object System.Drawing.Bitmap($size, $size, [System.Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.DrawImage($src, (New-Object System.Drawing.Rectangle(0, 0, $size, $size)),
  (New-Object System.Drawing.Rectangle(0, 0, $size, $size)), [System.Drawing.GraphicsUnit]::Pixel)
$src.Dispose(); $g.Dispose()

# --- canister: the largest connected warm region ------------------------------

$w = $size; $h = $size
$candidate = New-Object 'bool[]' ($w * $h)
for ($y = 0; $y -lt $h; $y++) {
  for ($x = 0; $x -lt $w; $x++) {
    $c = $bmp.GetPixel($x, $y)
    if ($c.A -eq 0) { continue }
    $hsl = ConvertTo-Hsl $c
    if ($hsl[1] -lt $SaturationFloor) { continue }
    if ($hsl[0] -gt 60 -and $hsl[0] -lt 330) { continue }
    $candidate[$y * $w + $x] = $true
  }
}

$visited = New-Object 'bool[]' ($w * $h)
$best = New-Object System.Collections.Generic.List[int]
for ($i = 0; $i -lt $candidate.Length; $i++) {
  if (-not $candidate[$i] -or $visited[$i]) { continue }
  $component = New-Object System.Collections.Generic.List[int]
  $stack = New-Object System.Collections.Generic.Stack[int]
  $stack.Push($i)
  while ($stack.Count -gt 0) {
    $j = $stack.Pop()
    if ($visited[$j] -or -not $candidate[$j]) { continue }
    $visited[$j] = $true
    $component.Add($j)
    $jx = $j % $w
    $jy = [int][Math]::Floor($j / $w)
    if ($jx -gt 0) { $stack.Push($j - 1) }
    if ($jx -lt $w - 1) { $stack.Push($j + 1) }
    if ($jy -gt 0) { $stack.Push($j - $w) }
    if ($jy -lt $h - 1) { $stack.Push($j + $w) }
  }
  if ($component.Count -gt $best.Count) { $best = $component }
}

$canister = New-Object 'bool[]' ($w * $h)
foreach ($j in $best) { $canister[$j] = $true }

# --- apply --------------------------------------------------------------------

for ($y = 0; $y -lt $h; $y++) {
  for ($x = 0; $x -lt $w; $x++) {
    $c = $bmp.GetPixel($x, $y)
    if ($c.A -eq 0) { continue }

    if ($canister[$y * $w + $x]) {
      # green canister, same recipe as the Biocide icon so the two match
      $hsl = ConvertTo-Hsl $c
      $s = [Math]::Min(0.98, $hsl[1] * 1.30 + 0.32)
      $l = 0.06 + $hsl[2] * 0.53
      $rgb = ConvertFrom-Hsl $Hue $s $l
      $bmp.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($c.A, $rgb[0], $rgb[1], $rgb[2]))
    }
    else {
      # darker gunmetal with a hint of green in the shadows
      $r = [int][Math]::Min(255, $c.R * $MetalGain)
      $gg = [int][Math]::Min(255, $c.G * ($MetalGain + $MetalTint))
      $b = [int][Math]::Min(255, $c.B * $MetalGain)
      $bmp.SetPixel($x, $y, [System.Drawing.Color]::FromArgb($c.A, $r, $gg, $b))
    }
  }
}

New-Item -ItemType Directory -Path $outDir -Force | Out-Null
$bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output "wrote $out ($($canister.Count) px scanned, canister $($best.Count) px)"

