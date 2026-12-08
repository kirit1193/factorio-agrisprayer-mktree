# uploads the dist zip to the mod portal
param(
  [string]$ApiKey = $env:FACTORIO_API_KEY,
  [string]$Zip,
  [string]$Category = "utilities",
  [string]$License = "default_mit",
  [string]$SourceUrl = "https://github.com/kirit1193/factorio-agrisprayer-mktree"
)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$info = Get-Content (Join-Path $root "info.json") -Raw | ConvertFrom-Json
$name = $info.name

if (-not $ApiKey) { throw "No API key. Set FACTORIO_API_KEY or pass -ApiKey." }
if (-not $Zip) { $Zip = Join-Path $root "dist/$($name)_$($info.version).zip" }
if (-not (Test-Path $Zip)) { throw "$Zip not found - run ./tools/package.ps1 first" }

$portal = "https://mods.factorio.com"
$headers = @{ Authorization = "Bearer $ApiKey" }

function Post-Portal($uri, $form) {
  try {
    return Invoke-RestMethod -Method Post -Uri $uri -Headers $headers -Form $form
  } catch {
    $body = $_.ErrorDetails.Message
    if (-not $body) { throw }
    return ($body | ConvertFrom-Json)
  }
}

Write-Output "init_upload $name"
$init = Post-Portal "$portal/api/v2/mods/releases/init_upload" @{ mod = $name }

$firstRelease = $false
if ($init.error -eq "UnknownMod") {
  Write-Output "mod does not exist on the portal yet, publishing it as a new mod"
  $init = Post-Portal "$portal/api/v2/mods/init_publish" @{ mod = $name }
  $firstRelease = $true
}

if (-not $init.upload_url) {
  throw "portal refused the upload: $($init.error) $($init.message)"
}

$form = @{ file = Get-Item $Zip }

if ($firstRelease) {
  # the new-mod upload endpoint accepts the listing metadata with the file
  $portalDoc = Join-Path $root "docs/PORTAL.md"
  if (Test-Path $portalDoc) { $form.description = Get-Content $portalDoc -Raw }
  $form.category = $Category
  $form.license = $License
  $form.source_url = $SourceUrl
  Write-Output "sending listing metadata (category=$Category, license=$License)"
}

Write-Output "uploading $([System.IO.Path]::GetFileName($Zip))"
$result = Invoke-RestMethod -Method Post -Uri $init.upload_url -Form $form

if (-not $result.success) {
  throw "upload failed: $($result.error) $($result.message)"
}

Write-Output "done: https://mods.factorio.com/mod/$name"
Write-Output "source: $SourceUrl"

