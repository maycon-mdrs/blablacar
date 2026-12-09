# Plano v2 — refinamento + implementação

Narrativa do *porquê* de cada transformação: [`passo-a-passo-abstrato-concreto.md`](passo-a-passo-abstrato-concreto.md)  
(ordem lógica vs ordem de prova, FAQ defensiva / nomes `u_users`, papel do `Blablacar_i`).

## Árvore

```mermaid
flowchart TB
  BC[Blablacar]
  BCR[BlablacarR]
  BCi[Blablacar_i]
  BC --- BCR
  BCR --- BCi
  subgraph imports ["Blablacar_i IMPORTS"]
    U[Users]
    T[Trips]
    R[Requests]
    H[History]
  end
  BCi --> U
  BCi --> T
  BCi --> R
  BCi --> H
  U --- Ui[Users_i]
  T --- Ti[Trips_i]
  R --- Ri[Requests_i]
  H --- Hi[History_i]
  CTX[Blablacar_ctx]
  CTXi[Blablacar_ctx_i]
  CTX --- CTXi
```

## Inventário

| Artefato | Papel |
|----------|--------|
| `Blablacar_ctx.mch` / `_i.imp` | carriers `1..N`, `user0`/…, `REPORT`, `VALUES` |
| `Blablacar.mch` | Fachada defensiva |
| `BlablacarR.ref` | Remove `ANY` |
| `Blablacar_i.imp` | IMPORTS Users, Trips, Requests, History |
| `Users.mch` / `Users_i.imp` | Usuários |
| `Trips.mch` / `Trips_i.imp` | Viagens |
| `Requests.mch` / `Requests_i.imp` | Pedidos |
| `History.mch` / `History_i.imp` | Histórico |
| `c/Main.c` | Interface burra |

## Partição

- **Users:** cadastro, verified, score
- **Trips:** viagem, occupation, status
- **Requests:** pedidos e status
- **History:** `h_history_len` / `h_hist`
- **Blablacar:** regras cruzadas; `_i` orquestra
