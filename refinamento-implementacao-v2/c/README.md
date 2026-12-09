# Pasta `c/` — código na raiz

```text
c/
  Main.c              ← manual (interface burra)
  Blablacar.h         ← Atelier (header da fachada)
  Blablacar_i.c       ← Atelier (corpo; nome típico do tradutor)
  Users.h / Users_i.c …
  scripts/
    sync-atelier.ps1  ← lang/c do Atelier → esta raiz
    build.ps1         ← compila a raiz → out/
  bridge/  ui/
  out/                ← .exe / .obj
```

Tudo que é **código C** fica na **raiz** de `c/` (não há mais `generated/`).

## Fluxo

```powershell
cd refinamento-implementacao-v2\c
powershell -ExecutionPolicy Bypass -File .\scripts\sync-atelier.ps1
powershell -ExecutionPolicy Bypass -File .\scripts\build.ps1
.\out\blablacar_cli.exe --demo
```

O tradutor costuma emitir `Modulo.h` + `Modulo_i.c` (como no Seats da disciplina). O sync copia os dois para cá; o build liga `Main.c` com todos os `*_i.c` da raiz.

Carriers do modelo são **0-based** (`USERS = 0..20`, …): exigência do C4B para arrays em C. A demo pode seguir usando ids `1`, `2`, …

## UI

```powershell
py -3 .\bridge\server.py
```
