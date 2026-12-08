# runs --create and the scenario test headlessly, in a throwaway mod directory
param(
  [string]$FactorioExe = $env:FACTORIO_EXE,
  [string]$TestRoot = (Join-Path ([System.IO.Path]::GetTempPath()) "fmk-devtest")
)

$ErrorActionPreference = "Stop"

$root = Split-Path -Parent $PSScriptRoot
$info = Get-Content (Join-Path $root "info.json") -Raw | ConvertFrom-Json
$name = $info.name

if (-not $FactorioExe) {
  $candidates = @(
    "E:\SteamLibrary\steamapps\common\Factorio\bin\x64\Factorio.exe",
    "C:\Program Files (x86)\Steam\steamapps\common\Factorio\bin\x64\Factorio.exe",
    "C:\Program Files\Factorio\bin\x64\Factorio.exe"
  )
  $FactorioExe = $candidates | Where-Object { Test-Path $_ } | Select-Object -First 1
}
if (-not $FactorioExe -or -not (Test-Path $FactorioExe)) {
  throw "Factorio.exe not found. Pass -FactorioExe or set FACTORIO_EXE."
}

$mods = Join-Path $TestRoot "mods"
$write = Join-Path $TestRoot "write"
$config = Join-Path $TestRoot "config.ini"
$map = Join-Path $TestRoot "map.zip"

Remove-Item -Recurse -Force $TestRoot -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Path $mods, $write -Force | Out-Null

$dest = Join-Path $mods $name
New-Item -ItemType Directory -Path $dest -Force | Out-Null
Get-ChildItem $root -Force | Where-Object { $_.Name -notin @("dist", ".git", "tests") } |
  ForEach-Object { Copy-Item $_.FullName (Join-Path $dest $_.Name) -Recurse -Force }

Copy-Item -Recurse (Join-Path $root "tests/probe-tree") (Join-Path $mods "probe-tree") -Force

@"
{
  "mods": [
    { "name": "base", "enabled": true },
    { "name": "$name", "enabled": true },
    { "name": "probe-tree", "enabled": true }
  ]
}
"@ | Set-Content (Join-Path $mods "mod-list.json") -Encoding utf8

@"
; version=13
[path]
read-data=__PATH__system-read-data__
write-data=$($write -replace '\\', '/')

[general]
locale=en
"@ | Set-Content $config -Encoding ascii

Write-Output "== validate prototypes (--create) =="
& $FactorioExe --config $config --mod-directory $mods --create $map 2>&1 | Select-Object -Last 8
if ($LASTEXITCODE -ne 0) { throw "prototype validation failed ($LASTEXITCODE)" }

Write-Output "== run scenario test =="
& $FactorioExe --config $config --mod-directory $mods --test-scenario "$name/agrisprayer-test" --test-ticks 1200 2>&1 |
  Select-Object -Last 45
if ($LASTEXITCODE -ne 0) { throw "scenario test failed ($LASTEXITCODE)" }

Write-Output "all good"


