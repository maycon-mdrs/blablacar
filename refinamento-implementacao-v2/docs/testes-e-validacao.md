# Testes e validação (v2)

Tutorial + caderno de resultados para ProB, Atelier-B, C gerado e UI.

## Visão rápida

```text
ProB (animar Blablacar.mch)
Atelier-B (type-check + POs + Translate → .c/.h)
Main.c (manual, só Blablacar.h / fachada)
UI HTML → ponte HTTP → Main CLI (burra)
```

**C gerado = automático (Atelier-B).** Manual = `Main` + UI/ponte. A UI **não** chama `Users.h` / `Trips.h` — só o Main da fachada (senão burla o `Blablacar_i`).

---

## 1. ProB — roteiro de animação

Abrir `Blablacar.mch` (+ ctx) no ProB.

### Cenário feliz

| # | Operação | Esperado |
|---|----------|----------|
| 1 | `register(1)` | `ok` |
| 2 | `register(2)` | `ok` |
| 3 | `verify_user(1)` | `ok` |
| 4 | `verify_user(2)` | `ok` |
| 5 | `create_trip(1, 1, 1, 2, 2, 10)` | `ok` (motorista 1, locs 1→2, 2 assentos) |
| 6 | `remaining_seats(1)` | `2` |
| 7 | `request_ride(1, 1, 2, 2)` | `ok` |
| 8 | `accept_request(1, 1)` | `ok` (motorista; viagem tende a `full`) |
| 9 | `start_trip(1, 1)` | `ok` (motorista) |
| 10 | `finish_trip(1, 1)` | `ok` (motorista) |
| 11 | `history_length` | `≥ 1` |

### Cenários `failed` (defensiva)

| Operação | Por quê |
|----------|---------|
| `register(1)` de novo | já cadastrado |
| `request_ride` com usuário não verificado | guarda |
| `create_trip` com origem = destino | guarda |
| `accept_request` em pedido inexistente / não pending | guarda |
| `finish_trip` sem `ongoing` | guarda |
| `cancel_trip(tt, uu)` com `uu ≠ driver(tt)` | só o motorista cancela |
| `start_trip` / `finish_trip` com `uu ≠ driver(tt)` | só o motorista inicia/conclui |
| `accept_request` / `refuse_request` com `uu ≠ driver` | só o motorista responde o pedido |
| `cancel_request(rq, uu)` com `uu ≠ req_passenger(rq)` | só quem pediu cancela o pedido |
| `user_exists` / `trip_exists` / `request_exists` | queries de descoberta (UI varre `1..32`) |

### Resultados ProB (preencher)

| Item | Resultado | Data / nota |
|------|-----------|-------------|
| Cenário feliz | _pendente_ | rodar na GUI |
| `failed` register duplicado | _pendente_ | |
| Invariante violado? | _não esperado_ | |

---

## 2. Atelier-B — verificação

Ordem: ver [`atelier-b.md`](atelier-b.md).

1. `Blablacar_ctx` → `Blablacar_ctx_i`
2. `Users` → `Users_i` (idem Trips, Requests, History)
3. `Blablacar` → `BlablacarR` → `Blablacar_i`

### Tabela de resultados (preencher na GUI)

| Componente | Type-check | POs | Óbvias / provadas | % | Nota |
|------------|------------|-----|-------------------|---|------|
| Blablacar_ctx / _i | | | | | |
| Users / Users_i | | | | | |
| Trips / Trips_i | | | | | |
| Requests / Requests_i | | | | | |
| History / History_i | | | | | |
| Blablacar | | | | | |
| BlablacarR | | | | | |
| Blablacar_i | | | | | |

POs não precisam do provador interativo (PDF); ter certeza da validade para a apresentação.

---

## 3. Gerar C (automático) e ligar UI

1. No Atelier-B: **Code generator** nas `*_i` (saída em `blablacarv2/lang/c`).
2. Sincronizar para a raiz de `c/`: `powershell -ExecutionPolicy Bypass -File ..\c\scripts\sync-atelier.ps1` (**não editar** o corpo gerado).
3. Compilar: `powershell -ExecutionPolicy Bypass -File ..\c\scripts\build.ps1`
4. Demo: `..\c\out\blablacar_cli.exe --demo`
5. UI: `py -3 ..\c\bridge\server.py` → abrir http://127.0.0.1:8765/

### Resultados locais

| Item | Resultado |
|------|-----------|
| `scripts/build.ps1` (MSVC `cl`) | depende do Translate ter emitido `.c` |
| `--demo` / `--cli` / ponte UI | após build OK |
| ProB / Atelier POs | _pendente (GUI)_ |
| Translate real (`.c` + `.h` na raiz de `c/`) | _pendente_ (hoje só `.h` no Atelier) |

Ajuste nomes em `Main.c` se o Atelier usar macros diferentes das esperadas.

---

## 4. Checklist entrega 2 (PDF)

- [ ] Revisão entrega 1 / ProB
- [ ] Visão do refinamento + Atelier-B
- [ ] Visão da implementação + Atelier-B
- [ ] Execução do C (Main `--demo` e/ou UI)
- [ ] Limitações e problemas encontrados

---

## 5. Problemas conhecidos / limitações

| Item | Status |
|------|--------|
| `probcli` / Atelier no PATH desta máquina | não encontrado — validação GUI manual |
| Carriers `1..N` + `VALUES` no ctx_i (+ `user0`/…) | limitam demo; tipam `min` e loops |
| Stub ≠ C gerado | só para exercitar UI; substituir antes da apresentação |
