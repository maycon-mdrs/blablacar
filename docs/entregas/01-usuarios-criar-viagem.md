# E1 — Usuários + Criar viagem

## 1. Range

Cobre o [README](../../README.md):

- **§1 Usuários** — cadastro, verificação, pontuação 0–5; requisito “verificado” para criar viagem
- **§2 Criar viagem** — origem, destino, vagas, preço; nasce `open`

**Artefato:** [`Blablacar_ctx.mch`](../../Blablacar_ctx.mch) (sets, constantes e propriedades) e [`Blablacar.mch`](../../Blablacar.mch) (`register`, `verify_user` e `create_trip` com corpo real; `SEES Blablacar_ctx`).

---

## 2. SETS / CONSTANTS

Declarados em [`Blablacar_ctx.mch`](../../Blablacar_ctx.mch). `Blablacar` os enxerga com `SEES` e não os redeclarar.

### SETS

| Set | Papel |
|-----|--------|
| `USERS` | Identificadores de usuários |
| `TRIPS` | Identificadores de viagens |
| `LOCATIONS` | Locais (origem/destino) |
| `REQUESTS` | Identificadores de pedidos — já no contexto; variáveis e operações na E2 |
| `TRIP_STATUS` | `{ open, full, ongoing, finished, cancelled }` — enum completo já declarado; E1 só usa `open` |
| `REQ_STATUS` | `{ pending, accepted, refused, cancelled_req }` — já no contexto; uso na E2 |

### CONSTANTS

| Constante | Significado | Restrição típica |
|-----------|-------------|------------------|
| `min_score` | Pontuação mínima para pedir carona (passageiro) | `min_score : 0..5` |
| `max_seats` | Máximo de vagas por viagem | `max_seats : NAT1` (ex.: 8) |

> `min_score` é declarado na E1 (domínio de usuário), mas a operação de pedir carona só aparece na E2.

---

## 3. VARIABLES

| Variável | Tipo (intenção) | Significado |
|----------|-----------------|-------------|
| `users` | `POW(USERS)` | Usuários cadastrados |
| `verified` | `users --> BOOL` (ou `POW(users)`) | Perfil verificado |
| `score` | `users --> 0..5` | Pontuação |
| `trips` | `POW(TRIPS)` | Viagens existentes |
| `driver` | `trips --> users` | Motorista da viagem |
| `origin` | `trips --> LOCATIONS` | Origem |
| `destination` | `trips --> LOCATIONS` | Destino |
| `seats` | `trips --> 1..max_seats` | Capacidade (vagas) |
| `price` | `trips --> NAT` | Preço por vaga (inclui `0`) |
| `trip_status` | `trips --> TRIP_STATUS` | Status da viagem |
| `occupation` | `trips --> NAT` | Contador de ocupação (E1: 0 ao criar) |

Estado ainda **não** modelado (E2+): pedidos, passageiros aceitos, histórico.

---

## 4. INVARIANT

### Texto (subset do §8 + tipagem)

- Domínio coerente: `verified`, `score` só para usuários em `users`; atributos de viagem só para `trips`.
- Pontuação ∈ `0..5`.
- Capacidade ∈ `1..max_seats`.
- Preço ∈ `NAT` (inclui `0`).
- Origem ≠ destino para toda viagem.
- Em E1, viagens criadas nascem `open` (já disponíveis para pedidos nas entregas seguintes).
- Status usados de fato na E1: apenas `open` (outros valores do enum ficam para entregas seguintes).

### Esboço B

```
users <: USERS &
verified : users --> BOOL &
score : users --> 0..5 &
trips <: TRIPS &
driver : trips --> users &
origin : trips --> LOCATIONS &
destination : trips --> LOCATIONS &
seats : trips --> 1..max_seats &
price : trips --> NAT &
trip_status : trips --> TRIP_STATUS &
occupation : trips --> NAT &
!t.(t : trips => origin(t) /= destination(t)) &
!t.(t : trips => trip_status(t) = open)
```

Invariantes de pedidos / motorista-não-passageiro / `open`⇔vaga livre / `full` ficam para E2+.

---

## 5. OPERATIONS

### Usuários

| Operação | Pré-condições | Efeito (implementado) |
|----------|---------------|------------------------|
| `register(u)` | `u : USERS` ∧ `u /: users` | inclui `u` em `users`, `verified(u) := FALSE`, `score(u) := 0` |
| `verify_user(u)` | `u : users` ∧ `verified(u) = FALSE` | `verified(u) := TRUE` |
| `set_score(u, n)` | `u : users` ∧ `n : 0..5` | `score(u) := n` (necessário para animar pedidos com `min_score = 3`) |

### Viagens

| Operação | Pré-condições | Efeito (implementado) |
|----------|---------------|------------------------|
| `create_trip(t, d, o, dest, n, p)` | `t : TRIPS` ∧ `t /: trips` ∧ `d : users` ∧ `verified(d) = TRUE` ∧ `o : LOCATIONS` ∧ `dest : LOCATIONS` ∧ `o /= dest` ∧ `n : 1..max_seats` ∧ `p : NAT` | inclui `t` em `trips`, preenche atributos, `trip_status(t) = open`, `occupation(t) = 0` |

---

## 6. Fora de escopo

- Pedido de carona e regras de pontuação mínima do passageiro → **E2**
- Aceitar / recusar, lotação `full`, não-determinismo → **E2**
- Cancelamentos → **E3**
- Iniciar / concluir, histórico, consultas completas → **E4**

---

## 7. Checklist ProB

> Preferências: ver [Antes de animar no ProB2-UI](README.md#antes-de-animar-no-prob2-ui) (`MAXINT` ≥ 20).

- [ ] Carregar `Blablacar.mch` (que vê `Blablacar_ctx`) sem erro de sintaxe
- [ ] Inicialização (`INITIALISATION`) deixa invariantes verdadeiros
- [ ] Animar `register` → `verify_user` → `set_score` → `create_trip`
- [ ] Recusar (guard falso) `create_trip` com origem = destino
- [ ] Recusar `create_trip` com motorista não verificado
- [ ] Confirmar que o estado muda como esperado após cada operação (`register`, `verify_user`, `set_score`, `create_trip`)
