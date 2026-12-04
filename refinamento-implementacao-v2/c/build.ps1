# Compila Main + fachada (stub ou generated/).
# Uso: pwsh .\build.ps1

$ErrorActionPreference = "Stop"
$Root = $PSScriptRoot
$Out = Join-Path $Root "blablacar_cli.exe"
$Gen = Join-Path $Root "generated"
$Stub = Join-Path $Gen "stub"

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

$useStub = $true
$realH = Join-Path $Gen "Blablacar.h"
if (Test-Path $realH) {
  $useStub = $false
  Write-Host "Usando C gerado em generated/ (Blablacar.h encontrado)."
} else {
  Write-Host "Usando stub em generated/stub/ (substitua pelo Translate do Atelier-B)."
}

$include = if ($useStub) { $Stub } else { $Gen }
$sources = @(Join-Path $Root "Main.c")

if ($useStub) {
  $sources += (Join-Path $Stub "Blablacar_stub.c")
} else {
  # Linka todos os .c gerados (exceto se só houver headers).
  $sources += Get-ChildItem $Gen -Filter "*.c" | ForEach-Object { $_.FullName }
  if ($sources.Count -eq 1) {
    Write-Error "generated/ tem Blablacar.h mas nenhum .c. Copie também os .c traduzidos."
  }
}

Write-Host "CC = $cc"
Write-Host "Sources:"
$sources | ForEach-Object { Write-Host "  $_" }

if ($cc -like "*cl.exe") {
  Push-Location $Root
  try {
    & $cc /nologo /W3 /I"$include" ($sources) /Fe:"$Out"
  } finally {
    Pop-Location
  }
} else {
  & $cc -std=c11 -Wall -Wextra -I"$include" @sources -o "$Out"
}

if ($LASTEXITCODE -ne 0) {
  Write-Error "Falha na compilação (exit $LASTEXITCODE)."
}

Write-Host "OK -> $Out"
Write-Host "Demo:  .\blablacar_cli.exe --demo"
Write-Host "UI:    python .\bridge\server.py"
