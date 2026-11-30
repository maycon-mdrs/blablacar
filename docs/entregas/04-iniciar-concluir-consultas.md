# E4 — Iniciar / concluir + status + consultas

## 1. Range

Implementado em [`Blablacar.mch`](../../Blablacar.mch) — [README](../../README.md) **§§6–9** (ciclo de vida restante, consolidação de status, consultas).

Depende de **E2/E3** (ocupação, pedidos, cancelamentos).

---

## 2. SETS / CONSTANTS

Reutiliza `TRIP_STATUS` / `REQ_STATUS` já introduzidos. Sem sets novos obrigatórios.

---

## 3. VARIABLES (novas)

| Variável | Intenção |
|----------|----------|
| `history_len` | Tamanho do histórico (`NAT`) |
| `hist` | Função injetora `1..history_len >-> trips` (posição → viagem `finished`) |

> A variável chama-se `hist` (e não `history_at`) para não colidir com a operação de consulta `history_at`.

Status `ongoing` e `finished` passam a ser alcançáveis via operações desta entrega.

> O histórico é estado interno indexado; **operações** nunca recebem nem devolvem a sequência inteira.

---

## 4. INVARIANT (a acrescentar)

- Viagem `ongoing` / `finished` / `cancelled` ⇒ sem pedidos `pending`
- Domínio de `hist` = `1..history_len`; imagem ⊆ viagens com `trip_status = finished`; `hist` injetora
- Ordem do histórico preservada (append ao concluir: `history_len := history_len + 1` e `hist(history_len+1) := t`)
- Demais invariantes de §7–§8 já cobertos em E1–E3 permanecem

---

## 5. OPERATIONS

Assinaturas **concretas** (só escalares); ver [convenção](README.md#assinaturas-concretas).

### Ciclo de vida

| Operação | Pré-condições / efeito |
|----------|-------------------------|
| `start_trip(tt)` | status `open` ou `full`; `occupation(tt) >= 1`; → `ongoing`; pedidos `pending` da viagem → `refused` |
| `finish_trip(tt)` | status `ongoing`; → `finished`; append de `tt` em `hist` |

### Consultas (§9) — leitura com retorno escalar

| Operação | Retorno | Significado |
|----------|---------|-------------|
| `nn <-- remaining_seats(tt)` | `NAT` | `seats(tt) - occupation(tt)` |
| `bb <-- is_verified(uu)` | `BOOL` | `verified(uu)` |
| `nn <-- user_score(uu)` | `0..5` | `score(uu)` |
| `st <-- get_trip_status(tt)` | `TRIP_STATUS` | `trip_status(tt)` |
| `st <-- get_req_status(rr)` | `REQ_STATUS` | `req_status(rr)` |
| `nn <-- get_req_seats(rr)` | `NAT` | `req_seats(rr)` |
| `bb <-- is_accepted_on(tt, uu)` | `BOOL` | `TRUE` se existe pedido `accepted` de `uu` em `tt` |
| `dd <-- get_driver(tt)` | `USERS` | motorista |
| `oo <-- get_origin(tt)` | `LOCATIONS` | origem |
| `de <-- get_destination(tt)` | `LOCATIONS` | destino |
| `pp <-- get_price(tt)` | `NAT` | preço por vaga |
| `nn <-- history_length` | `NAT` | `history_len` |
| `tt <-- history_at(ii)` | `TRIPS` | viagem na posição `ii` (`ii : 1..history_len`) |
| `nn <-- history_position(tt)` | `NAT` | índice de `tt` no histórico (`tt` já `finished`) |

---

## 6. Fora de escopo

- Alteração de pontuação pós-viagem (não especificado no README)
- Novos fluxos além do README
- Operações que devolvam conjuntos, sequências ou registros compostos

---

## 7. Checklist ProB

- [ ] `start_trip` exige ocupação ≥ 1 e status `open`/`full`
- [ ] Ao iniciar, não restam `pending`
- [ ] `finish_trip` só de `ongoing` e inclui no histórico
- [ ] Histórico só com `finished`; `history_at(i)` / `history_position(t)` coerentes
- [ ] Consultas cobrem a lista do §9 com retornos escalares
- [ ] Nenhuma assinatura usa conjunto / sequência / tupla
