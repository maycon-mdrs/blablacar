# Compila tudo na RAIZ de c/: Main.c + *.c do Atelier (ex.: Blablacar_i.c).
# Uso (a partir de c/):
#   powershell -ExecutionPolicy Bypass -File .\scripts\build.ps1
#
# Saida: out/blablacar_cli.exe

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot
$OutDir = Join-Path $Root "out"
$Out = Join-Path $OutDir "blablacar_cli.exe"

New-Item -ItemType Directory -Force -Path $OutDir | Out-Null

function Enter-VsDevShellIfNeeded {
  if (Get-Command cl -ErrorAction SilentlyContinue) { return $true }
  $vswhere = "${env:ProgramFiles(x86)}\Microsoft Visual Studio\Installer\vswhere.exe"
  if (-not (Test-Path $vswhere)) { return $false }
  $vsPath = & $vswhere -latest -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath
  if (-not $vsPath) { return $false }
  $vsDev = Join-Path $vsPath "Common7\Tools\Launch-VsDevShell.ps1"
  if (Test-Path $vsDev) {
    & $vsDev -Arch amd64 -SkipAutomaticLocation | Out-Null
    return [bool](Get-Command cl -ErrorAction SilentlyContinue)
  }
  return $false
}

function Find-Cc {
  foreach ($c in @("gcc", "clang", "cl")) {
    $cmd = Get-Command $c -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
  }
  if (Enter-VsDevShellIfNeeded) {
    $cmd = Get-Command cl -ErrorAction SilentlyContinue
    if ($cmd) { return $cmd.Source }
  }
  return $null
}

$cc = Find-Cc
if (-not $cc) {
  Write-Error "Nenhum compilador C encontrado (gcc/clang/cl). Instale MinGW ou use o Dev Prompt do MSVC."
}

$main = Join-Path $Root "Main.c"
$realH = Join-Path $Root "Blablacar.h"
# Qualquer .c do Atelier na raiz: Blablacar.c ou Blablacar_i.c, etc.
$atelierCs = @(Get-ChildItem $Root -File -Filter "*.c" | Where-Object { $_.Name -ne "Main.c" } | Sort-Object Name)

if (-not (Test-Path $main)) {
  Write-Error "Falta Main.c na raiz de c/: $Root"
}

if (-not (Test-Path $realH)) {
  Write-Error @"
Falta Blablacar.h na raiz de c/.
1) Atelier-B: Code generator nas *_i
2) powershell -ExecutionPolicy Bypass -File .\scripts\sync-atelier.ps1
"@
}

if ($atelierCs.Count -eq 0) {
  Write-Error @"
Na raiz de c/ so ha Main.c — faltam os .c do Atelier (ex.: Blablacar_i.c, Users_i.c).
1) No Atelier, Code generator nas *_i ate lang/c ter os .c
2) .\scripts\sync-atelier.ps1  (copia para esta raiz)
"@
}

$sources = @($main) + ($atelierCs | ForEach-Object { $_.FullName })

Write-Host "Raiz de c/: $Root"
Write-Host "Fontes: Main.c + $($atelierCs.Count) .c do Atelier"
Write-Host "CC = $cc"
$sources | ForEach-Object { Write-Host "  $_" }

Get-ChildItem $Root -File | Where-Object { $_.Extension -in ".obj", ".o" } | Remove-Item -Force
$legacyExe = Join-Path $Root "blablacar_cli.exe"
if (Test-Path $legacyExe) { Remove-Item $legacyExe -Force }

Push-Location $OutDir
try {
  # -I / /I = raiz de c/ (Main e headers do Atelier no mesmo lugar)
  if ($cc -like "*cl.exe") {
    & $cc /nologo /W3 /I"$Root" @sources /Fo"$OutDir\\" /Fe:"$Out"
  } else {
    & $cc -std=c11 -Wall -Wextra -I"$Root" @sources -o "$Out"
  }
} finally {
  Pop-Location
}

if ($LASTEXITCODE -ne 0) {
  Write-Error "Falha na compilacao (exit $LASTEXITCODE)."
}

Write-Host "OK -> $Out"
Write-Host "Demo:  .\out\blablacar_cli.exe --demo"
Write-Host "UI:    py -3 .\bridge\server.py"
