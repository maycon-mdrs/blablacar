# Plano: refinamento + implementação BlaBlaCar (R nos dois níveis)

Roteiro da **entrega 2**: refinamento, implementação, geração de C e interface burra. Espelha o estilo RobustFifo da aula 15, com refinamentos intermediários no topo e em cada componente.

Decisão de arquitetura correspondente: [`decisoes/02-refinamento-estruturado.md`](decisoes/02-refinamento-estruturado.md).

## Decisões travadas

- Estrutura: `Blablacar → BlablacarR → Blablacar_i`, com `IMPORTS` de `Users`, `Trips`, `Requests`, `History`; cada um com cadeia `M → R → _i`; `Blablacar_ctx → Blablacar_ctx_i`.
- Interface: **programação defensiva** — mutações retornam `REPORT = {ok, failed}` (estilo RobustFifo).
- Histórico: componente **`History` separado** (não fica dentro de `Trips`).
- A abstrata [`Blablacar.mch`](../Blablacar.mch) **mantém o estado completo** (padrão RobustFifo); os componentes existem para a implementação importar e ligar via invariante. Assinaturas defensivas entram na abstrata **antes** do refinamento.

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

  U --- UR[UsersR] --- Ui[Users_i]
  T --- TR[TripsR] --- Ti[Trips_i]
  R --- RR[RequestsR] --- Ri[Requests_i]
  H --- HR[HistoryR] --- Hi[History_i]

  CTX[Blablacar_ctx]
  CTXi[Blablacar_ctx_i]
  CTX --- CTXi
  BC -.-> CTX
  BCR -.-> CTX
  BCi -.-> CTX
  U -.-> CTX
  T -.-> CTX
  R -.-> CTX
  H -.-> CTX
```

## Inventário de arquivos

| Artefato | Papel |
|----------|--------|
| [`Blablacar_ctx.mch`](../Blablacar_ctx.mch) | Sets, constantes, `REPORT`, `max_hist` |
| [`Blablacar_ctx_i.imp`](../Blablacar_ctx_i.imp) | `VALUES` para carriers finitos |
| [`Blablacar.mch`](../Blablacar.mch) | Fachada abstrata defensiva (estado completo) |
| [`BlablacarR.ref`](../BlablacarR.ref) | Remove `ANY` |
| [`Blablacar_i.imp`](../Blablacar_i.imp) | `IMPORTS` + orquestração + ligação |
| `Users.mch` / `UsersR.ref` / `Users_i.imp` | Usuários |
| `Trips.mch` / `TripsR.ref` / `Trips_i.imp` | Viagens (sem histórico) |
| `Requests.mch` / `RequestsR.ref` / `Requests_i.imp` | Pedidos |
| `History.mch` / `HistoryR.ref` / `History_i.imp` | Histórico |
| [`c/Main.c`](../c/Main.c) | Interface burra |

## Partição de responsabilidades

**Users** — `register`, `verify_user`, `set_score`, consultas `is_verified` / `user_score`.

**Trips** — atributos e status de viagem, `occupation`, getters, `remaining_seats`.

**Requests** — pedidos, status, seats, links passageiro/viagem; ops atômicas de status.

**History** — `append`, `history_length`, `history_at`, `history_position`.

**Blablacar (fachada)** — regras cruzadas (`request_ride`, `accept_request`, cancelamentos, `start`/`finish`). Na `_i`, orquestra chamadas às importadas.

## Fases

### Fase 0 — Documentação, decisão e contexto

- Este arquivo + decisão 02.
- `REPORT` e `max_hist` no ctx; `Blablacar_ctx_i` com `VALUES`.

### Fase 1 — Abstrata defensiva

Mutações no padrão:

```b
rr <-- register(uu) =
  IF uu : USERS & uu /: users
  THEN rr := ok || ...
  ELSE rr := failed
  END
```

Consultas mantêm assinaturas escalares. Animar no ProB checando `rr = ok`.

### Fase 2 — Componentes abstratos

`Users`, `Trips`, `Requests`, `History` com `SEES Blablacar_ctx`. Invariantes locais nos componentes; cruzados na fachada.

### Fase 3 — `BlablacarR`

Eliminar não-determinismo (`auto_accept_fitting` com `min`; `history_position` determinado no componente History).

### Fase 4 — `*R` dos componentes

Refinamento de dados (arrays / funções totais / contadores) com invariante de ligação.

### Fase 5 — `*_i` e `Blablacar_i`

Construtores traduzíveis; `Blablacar_i` importa os quatro e liga o estado abstrato ao concreto.

### Fase 6 — Código e interface

Tradução Atelier-B + `Main.c` burro (só headers; interpreta `ok`/`failed`).

### Fase 7 — Verificação e apresentação

Type-check + POs; atualizar visão/entregas para assinaturas defensivas.

## Ordem de implementação

1. Docs + decisão 02
2. `REPORT` / `max_hist` no ctx + `Blablacar_ctx_i`
3. Defensiva em `Blablacar.mch`
4. Quatro `.mch` componentes
5. `BlablacarR`
6. `HistoryR` / `History_i`
7. `Users*`, `Trips*`, `Requests*`
8. `Blablacar_i`
9. `Main.c` + demo

## Riscos

- Ops cruzadas concentram complexidade em `Blablacar_i`; componentes precisam expor ops atômicas suficientes.
- Carriers finitos em `VALUES` limitam a demo — documentar como limitação.
- Mudança defensiva altera a animação da entrega 1; mesmo cenário, checando `rr`.
