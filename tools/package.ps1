# builds dist/<name>_<version>.zip from the paths listed in .modfiles
param(
  [switch]$KeepStaging
)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$info = Get-Content (Join-Path $root "info.json") -Raw | ConvertFrom-Json
$name = $info.name
$version = $info.version
$dist = Join-Path $root "dist"
$staging = Join-Path $dist "staging"
$target = Join-Path $staging "$($name)_$version"
$zip = Join-Path $dist "$($name)_$version.zip"

if ((-not $name) -or (-not $version)) {
  throw "info.json is missing name or version"
}

if (Test-Path $staging) { Remove-Item -Recurse -Force $staging }
New-Item -ItemType Directory -Path $target -Force | Out-Null
New-Item -ItemType Directory -Path $dist -Force | Out-Null

function ConvertTo-GlobRegex([string]$glob) {
  $escaped = [regex]::Escape($glob.Trim())
  $escaped = $escaped -replace '\\\*\\\*', '@@ANY@@'
  $escaped = $escaped -replace '\\\*', '[^/]*'
  $escaped = $escaped -replace '@@ANY@@', '.*'
  return "^$escaped$"
}

$patterns = Get-Content (Join-Path $root ".modfiles") |
  ForEach-Object { $_.Trim() } |
  Where-Object { $_ -and -not $_.StartsWith("#") }

$files = Get-ChildItem -Path $root -Recurse -File |
  Where-Object { $_.FullName -notmatch '\\dist\\' }

$matched = New-Object System.Collections.Generic.HashSet[string]

foreach ($pattern in $patterns) {
  $regex = ConvertTo-GlobRegex $pattern
  $hits = @()
  foreach ($file in $files) {
    $rel = [System.IO.Path]::GetRelativePath($root, $file.FullName) -replace '\\', '/'
    if ($rel -match $regex) { $hits += $file; [void]$matched.Add($rel) }
  }
  if ($hits.Count -eq 0) {
    throw ".modfiles pattern '$pattern' matched nothing"
  }
  foreach ($file in $hits) {
    $rel = [System.IO.Path]::GetRelativePath($root, $file.FullName)
    $dest = Join-Path $target $rel
    New-Item -ItemType Directory -Path (Split-Path -Parent $dest) -Force | Out-Null
    Copy-Item $file.FullName $dest -Force
  }
}

if (-not $matched.Contains("info.json")) { throw "info.json did not make it into the zip" }
if (-not $matched.Contains("thumbnail.png")) { throw "thumbnail.png did not make it into the zip" }

if (Test-Path $zip) { Remove-Item -Force $zip }
Compress-Archive -Path $target -DestinationPath $zip -CompressionLevel Optimal

if (-not $KeepStaging) { Remove-Item -Recurse -Force $staging }

$size = [math]::Round((Get-Item $zip).Length / 1KB, 1)
Write-Output "packaged $zip ($size KB, $($matched.Count) files)"

