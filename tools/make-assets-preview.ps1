# contact sheet of the shipped images, for docs only
Add-Type -AssemblyName System.Drawing

# Builds docs/assets-preview.png: a labelled contact sheet of every image asset
# the mod ships, next to the vanilla icons it derives from. Documentation only,
# not part of the release zip.

$root = Split-Path -Parent $PSScriptRoot
$base = "E:\SteamLibrary\steamapps\common\Factorio\data\base\graphics\icons"

$panels = @(
  @{ Path = "$base\flamethrower-ammo.png"; Crop = 64; SrcX = 0; Label = "vanilla canister" },
  @{ Path = (Join-Path $root "graphics\biocide.png"); Crop = 64; Label = "biocide.png" },
  @{ Path = (Join-Path $root "graphics\agrisprayer.png"); Crop = 64; Label = "agrisprayer.png" },
  @{ Path = (Join-Path $root "thumbnail.png"); Crop = 144; Label = "thumbnail.png" }
)

$cell = 150
$width = $panels.Count * $cell
$height = 190

$bmp = New-Object System.Drawing.Bitmap($width, $height)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
$g.Clear([System.Drawing.Color]::FromArgb(255, 22, 28, 22))

$font = New-Object System.Drawing.Font("Segoe UI", 12, [System.Drawing.FontStyle]::Regular, [System.Drawing.GraphicsUnit]::Pixel)
$brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(230, 232, 238, 224))
$fmt = New-Object System.Drawing.StringFormat
$fmt.Alignment = [System.Drawing.StringAlignment]::Center

for ($i = 0; $i -lt $panels.Count; $i++) {
  $panel = $panels[$i]
  $img = [System.Drawing.Image]::FromFile($panel.Path)
  $scale = 128.0 / $panel.Crop
  $w = [int]($panel.Crop * $scale)
  $h = [int]($panel.Crop * $scale)
  $x = $i * $cell + [int](($cell - $w) / 2)
  $srcX = 0
  if ($panel.ContainsKey("SrcX")) { $srcX = $panel.SrcX }
  $g.DrawImage($img,
    (New-Object System.Drawing.Rectangle($x, 12, $w, $h)),
    (New-Object System.Drawing.Rectangle($srcX, 0, $panel.Crop, $panel.Crop)),
    [System.Drawing.GraphicsUnit]::Pixel)
  $img.Dispose()
  $g.DrawString($panel.Label, $font, $brush, ($i * $cell + $cell / 2), 156, $fmt)
}

$g.Dispose()
$outDir = Join-Path $root "docs"
New-Item -ItemType Directory -Path $outDir -Force | Out-Null
$out = Join-Path $outDir "assets-preview.png"
$bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$bmp.Dispose()
Write-Output "wrote $out"

