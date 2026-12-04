# Artefatos C gerados (Atelier-B)

Enquanto **não** houver `Blablacar.h` nesta pasta, `build.ps1` usa o stub em [`stub/`](stub/) só para exercitar Main/UI.

## Checklist Translate (quando tiver o C gerado)

1. No Atelier-B, rode **Translate** nas implementações (`Blablacar_i`, módulos `_i`, …).
2. Copie **todos** os `.c` / `.h` gerados para **esta pasta** (`c/generated/`).
3. Confirme que existe `c/generated/Blablacar.h` (o build detecta esse arquivo e deixa de usar o stub).
4. **Não edite** o corpo gerado.
5. `powershell -ExecutionPolicy Bypass -File ..\build.ps1`
6. Se a compilação falhar por nomes de tipos/macros, ajuste **apenas** `../Main.c` (único código C manual além da UI).
7. Smoke: `.\blablacar_cli.exe --demo` e a UI (`python ..\bridge\server.py`).

A interface manual (`Main.c`) deve usar apenas a API da fachada (`Blablacar.h`), não `Users.h` / `Trips.h` / etc.

Inclua na fachada (já no modelo B) as queries `user_exists` / `trip_exists` / `request_exists` usadas pela UI para descobrir ids no carrier `1..MAX`.
