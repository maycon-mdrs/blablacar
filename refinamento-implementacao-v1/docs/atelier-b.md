# Atelier-B — árvore da entrega 2

Checklist para montar o projeto no Atelier-B e gerar código. O type-check/tradução rodam na ferramenta (não neste repositório).

## Componentes a incluir

| Camada | Arquivos |
|--------|----------|
| Contexto | `Blablacar_ctx.mch`, `Blablacar_ctx_i.imp` |
| Fachada | `Blablacar.mch`, `BlablacarR.ref`, `Blablacar_i.imp` |
| Users | `Users.mch`, `UsersR.ref`, `Users_i.imp` |
| Trips | `Trips.mch`, `TripsR.ref`, `Trips_i.imp` |
| Requests | `Requests.mch`, `RequestsR.ref`, `Requests_i.imp` |
| History | `History.mch`, `HistoryR.ref`, `History_i.imp` |

## Ordem sugerida de verificação

1. `Blablacar_ctx` / `Blablacar_ctx_i`
2. `Users` → `UsersR` → `Users_i`
3. `Trips` → `TripsR` → `Trips_i`
4. `Requests` → `RequestsR` → `Requests_i`
5. `History` → `HistoryR` → `History_i`
6. `Blablacar` (ProB + POs abstratas)
7. `BlablacarR`
8. `Blablacar_i` (IMPORTS dos quatro)

## POs

Não é obrigatório fechar todas no provador interativo; o grupo deve saber explicar as de **invariante de ligação** e as dos **loops** (`WHILE` + `INVARIANT` + `VARIANT`).

## Tradução

Após traduzir, use [`c/Main.c`](../c/Main.c) como interface. Ajuste includes/tipos conforme os headers gerados. Ver [`c/README.md`](../c/README.md).

## Limitação documentável

`VALUES` em `Blablacar_ctx_i` fixam carriers finitos (`USERS = 1..20`, etc.). Isso limita quantos usuários/viagens/pedidos a demo comporta — esperado na geração de código B.
