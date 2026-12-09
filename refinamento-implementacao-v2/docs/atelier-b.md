# Atelier-B — árvore v2

## Arquivos

| Camada | Arquivos |
|--------|----------|
| Contexto | `Blablacar_ctx.mch`, `Blablacar_ctx_i.imp` |
| Fachada | `Blablacar.mch`, `BlablacarR.ref`, `Blablacar_i.imp` |
| Users | `Users.mch`, `Users_i.imp` |
| Trips | `Trips.mch`, `Trips_i.imp` |
| Requests | `Requests.mch`, `Requests_i.imp` |
| History | `History.mch`, `History_i.imp` |

Sem `*R` nos componentes (`UsersR`, etc.).

## Ordem de verificação

1. `Blablacar_ctx` / `_i`
2. `Users` → `Users_i`
3. `Trips` → `Trips_i`
4. `Requests` → `Requests_i`
5. `History` → `History_i`
6. `Blablacar` → `BlablacarR` → `Blablacar_i`

Explicação didática (o `.ref` não é “cortado” em módulos; o `_i` importa as abstratas): seção **Ordem: o que vem antes do quê** em [`passo-a-passo-abstrato-concreto.md`](passo-a-passo-abstrato-concreto.md).

## Tradução

Após o Code generator (`lang/c`), rode [`../c/scripts/sync-atelier.ps1`](../c/scripts/sync-atelier.ps1) e [`../c/scripts/build.ps1`](../c/scripts/build.ps1). A interface manual é [`../c/Main.c`](../c/Main.c). Carriers finitos em `VALUES` limitam a demo.

## Pegadinhas do type-check (v2)

| Problema | Correção no projeto |
|----------|---------------------|
| Parâmetro sem tipo (`uu has not been typed`) | Mutações: `PRE uu : USERS THEN IF … ok/failed` |
| `min` exige conjunto inteiro | Carriers `USERS = 0..20` etc. no `PROPERTIES` (não `SETS` deferido) |
| Literal sem tipo de carrier | `user0`/`trip0`/… no ctx (`: CARRIER & = 0`); usar no init/`WHILE` (padrão `ee0` RobustFifo) |
| “constants have not been valued” | `VALUES` completo em `Blablacar_ctx_i` (`CONCRETE_CONSTANTS`) |
| Identificador com 1 caractere (`r`) | Usar `rx` / `rq` (≥ 2 caracteres) |
| B0: parâmetro tipado com variável abstrata (`tt : trips`) | Tipar no carrier concreto primeiro: `tt : TRIPS & tt : trips` |
| C4B: *lower bound of array should be zero* | Domínio dos arrays concretos com ínfimo 0 (`USERS = 0..20`, `h_arr : 0..max_hist --> …`) |
