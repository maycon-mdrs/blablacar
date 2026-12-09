# Copia o C do Atelier-B para a RAIZ de c/ (junto com Main.c).
# Uso (a partir de c/):
#   powershell -ExecutionPolicy Bypass -File .\scripts\sync-atelier.ps1
#
# Nunca apaga nem sobrescreve Main.c.
# Aceita nomes do tradutor: Blablacar.h + Blablacar_i.c (padrao Seats/ComenC).

$ErrorActionPreference = "Stop"
$Root = Split-Path -Parent $PSScriptRoot

$DefaultAtelierLangC = Join-Path $env:USERPROFILE `
  "OneDrive\Documentos\UF\DIM0516-METODOS-FORMAIS-DE-ENGENHARIA-DE-SOFTWARE\atividades\Exerccios_Captulo_01\arquivos\blablacarv2\lang\c"

$Src = if ($env:BLABLACAR_ATELIER_C) { $env:BLABLACAR_ATELIER_C } else { $DefaultAtelierLangC }

if (-not (Test-Path $Src)) {
  Write-Error "Pasta do Translate nao encontrada:`n  $Src`nDefina BLABLACAR_ATELIER_C ou rode o Code generator no Atelier-B."
}

$atelierBases = @(
  "Blablacar", "Blablacar_ctx",
  "Users", "Trips", "Requests", "History"
)

# Limpa so artefatos do Atelier na raiz (mantem Main.c).
foreach ($base in $atelierBases) {
  foreach ($name in @("$base.h", "$base.c", "${base}_i.c")) {
    $path = Join-Path $Root $name
    if (Test-Path $path) { Remove-Item $path -Force }
  }
}

$files = @(Get-ChildItem $Src -File | Where-Object { $_.Extension -in ".c", ".h" })
if ($files.Count -eq 0) {
  Write-Error "Nenhum .c/.h em:`n  $Src"
}

foreach ($f in $files) {
  if ($f.Name -ieq "Main.c") { continue }
  Copy-Item -Path $f.FullName -Destination (Join-Path $Root $f.Name) -Force
}

$hs = @(Get-ChildItem $Root -File -Filter "*.h")
$cs = @(Get-ChildItem $Root -File -Filter "*.c" | Where-Object { $_.Name -ne "Main.c" })

Write-Host "Origem (Atelier lang/c): $Src"
Write-Host "Destino (raiz de c/):    $Root"
Write-Host ("Na raiz: {0} .h, {1} .c do Atelier (+ Main.c)" -f $hs.Count, $cs.Count)
($hs + $cs | Sort-Object Name) | ForEach-Object { Write-Host ("  " + $_.Name) }

if (-not (Test-Path (Join-Path $Root "Blablacar.h"))) {
  Write-Error "Faltou Blablacar.h na raiz de c/ apos o sync."
}

if ($cs.Count -eq 0) {
  Write-Error @"
So ha .h na raiz de c/ — o Atelier ainda nao emitiu .c.
Esperado em lang/c (exemplo Seats): Blablacar_i.c, Users_i.c, Blablacar_ctx_i.c, ...
No Atelier: selecione so as *_i -> Code generator, depois rode este sync de novo.
"@
}

Write-Host "OK — fontes na raiz de c/. Rode: powershell -ExecutionPolicy Bypass -File .\scripts\build.ps1"
