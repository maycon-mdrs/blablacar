# Decisão 02 (v2) — Refinamento enxuto (com History)

## Status

Aceita (versão 2).

## Contexto

A v1 usava quatro componentes com `M→R→_i`. A v2 corta os `*R` intermediários dos componentes, mas mantém **History** separado.

## Decisão

1. `Blablacar → BlablacarR → Blablacar_i` com `IMPORTS Users, Trips, Requests, History`.
2. Componentes: `M → _i` (sem `UsersR` / `TripsR` / `RequestsR` / `HistoryR`).
3. Histórico em **History** (`h_history_len`, `h_hist`).
4. Programação defensiva `ok`/`failed` na fachada (`PRE` tipagem + `IF`).
5. Carriers inteiros `1..N` + testemunhos `user0`/… (para `min` e loops tiparem).
6. Trabalho isolado em `refinamento-implementacao-v2/`.

## Motivos

- Menos cadeias de prova que a v1 (sem `*R` nos componentes).
- History isolado facilita `append` / `history_position` e a fala na apresentação.
- `BlablacarR` no topo preserva o passo de refinamento (remoção de `ANY`).

## Consequências

- Quatro importações em `Blablacar_i`.
- Distância abstrato→`_i` maior nos componentes; se POs pesarem, reintroduzir `*R` pontualmente.
