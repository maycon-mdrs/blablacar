# E3 — Cancelamentos

## 1. Range

Implementado em [`Blablacar.mch`](../../Blablacar.mch) — [README](../../README.md) **§5**.

Depende de **E2** (pedidos com status e ocupação).

---

## 2. SETS / CONSTANTS

Nenhum set novo obrigatório. Reutiliza `REQ_STATUS` (`cancelled_req`) e `TRIP_STATUS` (`cancelled`).

---

## 3. VARIABLES

Sem variáveis novas; efeito sobre:

- `req_status`
- `occupation`
- `trip_status` (`full` → `open` ao liberar vagas; viagem → `cancelled`)

---

## 4. INVARIANT (a reforçar)

- Cancelar pedido `accepted` restaura ocupação coerente (`occupation <= seats`)
- Se viagem estava `full` e liberou vaga → volta a `open`
- Viagem `ongoing` / `finished` / `cancelled` ⇒ sem pedidos `pending`
- Não cancelar viagem `ongoing` / `finished` (guards)

---

## 5. OPERATIONS

| Operação | Pré-condições / efeito |
|----------|-------------------------|
| `cancel_request(rr)` | `req_status(rr) : {pending, accepted}` e viagem em `{open, full}`; se `accepted`, libera `req_seats(rr)` e força `open`; pedido → `cancelled_req` |
| `cancel_trip(tt)` | `trip_status(tt) : {open, full}`; viagem → `cancelled`; pedidos ativos → `cancelled_req`; `occupation(tt) := 0` |

---

## 6. Fora de escopo

- Iniciar / concluir viagem → **E4**
- Histórico e consultas → **E4**
- Cancelamento de viagem já em andamento ou concluída (explicitamente fora)

---

## 7. Checklist ProB

- [ ] Cancelar `pending` não altera ocupação
- [ ] Cancelar `accepted` reduz ocupação e pode reabrir `full` → `open`
- [ ] `cancel_trip` marca viagem e pedidos ativos corretamente
- [ ] Guards bloqueiam cancelar `ongoing` / `finished`
