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

Após traduzir, use [`../c/Main.c`](../c/Main.c). Carriers finitos em `VALUES` limitam a demo.
