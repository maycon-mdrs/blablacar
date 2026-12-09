# Passo a passo: do abstrato ao concreto (v2)

Roteiro narrativo do que foi feito em `refinamento-implementacao-v2/`: **o que mudou em cada camada**, **como as operações funcionavam / funcionam**, e **por que** saímos do jeito X no abstrato para o jeito Y no refinamento/implementação.

Este texto é autocontido para as mudanças principais. Teoria geral (padrões de prova): [`../GUIA-ABSTRATO-PARA-CONCRETO.md`](../GUIA-ABSTRATO-PARA-CONCRETO.md). Árvore/ADR: [`plano-refinamento-implementacao.md`](plano-refinamento-implementacao.md), [`decisoes/02-refinamento-estruturado.md`](decisoes/02-refinamento-estruturado.md).

---

## Visão geral das camadas

```text
Blablacar.mch          ← especificação (o quê + pode ANY)
        ↓ REFINES
BlablacarR.ref         ← mesma interface; escolha determinada; PRE das queries some
        ↓ REFINES
Blablacar_i.imp        ← orquestra IMPORTS; sem estado próprio (só gluing)
        ↓ IMPORTS
Users / Trips / Requests / History     ← estado fatiado (ainda abstrato)
        ↓ cada um com _i
Users_i / Trips_i / Requests_i / History_i   ← arrays + WHILE (código gerável)
```

Assinatura das operações da fachada **não muda** ao longo da cadeia. O que muda é *como* o efeito é obtido.

### Ordem: o que vem antes do quê

Há duas ordens úteis — não confundir.

**Ordem lógica (quem refina / importa quem):**

```text
Blablacar_ctx.mch  ← dicionário (enumerados, carriers 1..N, user0/trip0/…); todo mundo SEES
Blablacar_ctx_i    ← VALUES concretos (espelha PROPERTIES; obrigatório no Atelier-B)

Blablacar.mch      ← fachada abstrata (estado inteiro + regras + ANY)
    ↓ REFINES
BlablacarR.ref     ← mesma fachada, determinada (ainda com VARIABLES próprias)
    ↓ REFINES
Blablacar_i.imp    ← implementação da fachada: IMPORTS + gluing + orquestra
    ↓ IMPORTS
Users.mch / Trips.mch / Requests.mch / History.mch   ← pedaços abstratos
    ↓ cada um REFINES
Users_i / Trips_i / Requests_i / History_i           ← arrays + WHILE
```

**Ordem de verificação no Atelier-B** (ver também [`atelier-b.md`](atelier-b.md)):

1. `Blablacar_ctx` → `Blablacar_ctx_i`
2. `Users` → `Users_i` (e o mesmo para Trips, Requests, History)
3. `Blablacar` → `BlablacarR` → `Blablacar_i`

Os módulos entram **antes** do `Blablacar_i` na prova porque a fachada `_i` **importa** as abstratas (e a geração de C precisa das `_i` dos módulos).

**O que *não* acontece:** o `BlablacarR.ref` **não** é “cortado” em quatro `.mch`. O `.ref` continua monolítico. Os módulos são máquinas **novas** com fatias do estado; o `Blablacar_i` é a ponte (`REFINES BlablacarR` + `IMPORTS` + `users = u_users & …`).

### FAQ rápidas

**Todas as operações já deveriam ser defensivas?**  
Nas **mutações** da fachada (e dos módulos), nesta entrega **sim**: retorno `REPORT` com `IF … ok … ELSE failed`, para a `Main.c` burra e porque `PRE` não vai para C.  
Nas **queries** (`remaining_seats`, `get_driver`, …) o padrão da v2 é outro: na abstrata ainda há `PRE` (contrato); no `.ref`/`_i` viram `BEGIN` / leitura direta. Não precisam devolver `ok`/`failed` — devolvem um valor. Alternativa didática rejeitada pelo grupo na v1: ops `can_*` em vez de defensiva nas mutações.

**Por que `users` na fachada e `u_users` no módulo (e não o mesmo nome)?**  
No `Blablacar_i`, as variáveis **abstratas** da fachada refinada (`users`, `trips`, …) e as variáveis **importadas** (`u_users`, `t_trips`, …) aparecem **no mesmo** invariante de ligação:

```text
users = u_users & trips = t_trips & …
```

Se o módulo também se chamasse `users`, haveria **colisão de nomes** no Atelier-B (`IMPORTS` traz as variáveis da peça para o escopo da implementação). Por isso o **prefixo** (`u_`, `t_`, `r_`, `h_`) evita colisão, e o **resto do nome espelha a fachada de propósito** (`u_users` ↔ `users`, `t_trips` ↔ `trips`, `h_hist` ↔ `hist`, `t_trip_status` ↔ `trip_status`) para o gluing ficar legível à vista. O mesmo vale para ops (`register` na fachada vs `u_register` no módulo): a fachada mantém a API externa; o módulo tem nomes próprios para a fachada chamar sem ambiguidade.

**O que muda de verdade no passo 1 (`Blablacar` → `BlablacarR`):**

| Item | Muda? |
|------|--------|
| Variáveis / inicialização | Não |
| Mutações “normais” (`register`, `accept_request`, `cancel_trip`, …) | Não (mesmo corpo) |
| Invariante | Sim — só tipagem no `.ref` |
| `auto_accept_fitting` | Sim — `ANY` → `min` |
| `history_position` | Sim — `ANY` → `hist~` |
| Queries (`remaining_seats`, `is_verified`, …) | Sim — `PRE` → `BEGIN` |

---

## Passo 0 — Ponto de partida: `Blablacar.mch`

**Papel:** máquina única com todo o estado e as regras de negócio.

### Estado (lembrete rápido)

| Grupo | Variáveis | Ideia |
|-------|-----------|--------|
| Usuários | `users`, `verified`, `score` | Quem existe, se está verificado, nota 0..5 |
| Viagens | `trips`, `driver`, `origin`, `destination`, `seats`, `price`, `trip_status`, `occupation` | Anúncio + ocupação atual |
| Pedidos | `requests`, `req_trip`, `req_passenger`, `req_seats`, `req_status` | Solicitação de assentos numa viagem |
| Histórico | `history_len`, `hist` | Sequência injetora das viagens `finished` |

Status de viagem: `open | full | ongoing | finished | cancelled`.  
Status de pedido: `pending | accepted | refused | cancelled_req`.  
Mutações devolvem `REPORT = {ok, failed}`.

### Invariante (duas camadas)

1. **Tipagem** — `users <: USERS`, `driver : trips --> users`, `hist : 1..history_len >-> trips`, etc.
2. **Regras de negócio** — entre outras:
   - origem ≠ destino;
   - passageiro ≠ motorista da viagem do pedido;
   - `req_seats` e `occupation` respeitam `seats`;
   - `open` ⇒ ainda há vaga; `full` ⇒ lotado;
   - no máximo um pedido `pending`/`accepted` por par (passageiro, viagem);
   - viagem `ongoing`/`finished`/`cancelled` não tem `pending`;
   - entradas de `hist` são viagens `finished`.

### Estilo das operações

| Tipo | Forma na abstrata | Exemplo |
|------|-------------------|---------|
| Mutação defensiva | `PRE` tipagem + `IF` guarda → `ok`/`failed` | `register`, `create_trip` (padrão RobustFifo) |
| Query com contrato | `PRE P THEN resultado END` | `remaining_seats`, `get_driver` |
| Escolha livre | `ANY x WHERE P THEN …` | `auto_accept_fitting`, `history_position` |

**Por que a defensiva já entra no `Blablacar.mch` (e não só no `.ref`).**  
No B clássico (e no Event-B por analogia), refinar é **restringir** o que a abstrata já permitia — tipicamente fechar `ANY` / não-determinismo — sem inventar desfecho observável novo nem mudar a assinatura externa. Se a abstrata ficasse no estilo da entrega 1 (`register(uu)` com `PRE` forte, sem saída) e o `BlablacarR` trouxesse `rr <-- register` + `ELSE rr := failed`, o passo deixaria de ser “mesma op, escolha mais determinada”: apareceria um retorno `REPORT` e a chamada inválida deixaria de ser ilegal (`PRE`) para virar execução legal com `failed`. Isso quebra o contrato de refinamento.

Por isso as assinaturas defensivas fecham **na abstrata, antes do refinamento** (mesma orientação do plano da v1). O diff real confirma: no `BlablacarR`, `register`, `create_trip`, `accept_request` (e as demais mutações defensivas) são **cópia idêntica** do `.mch`; o `.ref` só mexe de verdade em `auto_accept_fitting`, `history_position` e no envelope `PRE`→`BEGIN` das queries.

Há ainda o motivo de implementação: `PRE` **não** é traduzido para C; a `Main.c` “burra” precisa poder chamar sempre e ler `ok`/`failed`. Modelar a recusa já na máquina abstrata deixa ProB, `.ref` e `_i` alinhados ao mesmo contrato.

Nesta camada ainda **não** pensamos em arrays, loops ou ordem de varredura.

### Operações que vão mudar depois (como estão aqui)

#### `auto_accept_fitting` — o que faz

Aceita **automaticamente um** pedido que:

- está `pending`;
- a viagem dele está `open`;
- `occupation + req_seats ≤ seats`.

Efeito do sucesso:

1. `req_status(rq) := accepted`;
2. aumenta `occupation` da viagem;
3. se encheu (`occupation + req_seats = seats`): viagem vira `full` e os **outros** `pending` da mesma viagem viram `refused`;
4. senão: só aceita aquele pedido;
5. se não há elegível: `failed`.

**Como escolhe o pedido na abstrata:** `ANY` — qualquer elegível serve.

```b
IF #rq.( … elegível … ) THEN
  ANY rq WHERE … elegível …
  THEN
    /* aceita rq; se lotou, recusa outros pending da viagem */
  END
ELSE
  rr := failed
END
```

**Exemplo:** elegíveis `{r3, r7, r12}`. A abstrata permite aceitar `r3` **ou** `r7` **ou** `r12`. Todas as execuções são corretas; a spec não fixa qual.

#### `history_position(tt)` — o que faz

Dado uma viagem `tt` que já está no histórico (`finished` e em `ran(hist)`), devolve o índice `ii` tal que `hist(ii) = tt`.

**Como descobre o índice na abstrata:**

```b
PRE
  tt : trips & trip_status(tt) = finished & tt : ran(hist)
THEN
  ANY ii WHERE
    ii : 1..history_len & hist(ii) = tt
  THEN
    nn := ii
  END
END
```

Como `hist` é injetora (`>->`), existe no máximo um `ii` — mas a escrita ainda é `ANY` (não-determinismo “de aparência”).

#### Queries com `PRE` — o que significam

Exemplo típico:

```b
nn <-- remaining_seats(tt) =
  PRE tt : trips THEN
    nn := seats(tt) - occupation(tt)
  END
```

`PRE` = contrato: o chamador **só pode** chamar se `tt` for viagem existente. Se chamar fora disso, a operação é ilegal (PO / animação). Não é um `IF` que devolve `failed`.

Lista de queries assim na abstrata: `remaining_seats`, `is_verified`, `user_score`, `get_trip_status`, `get_req_status`, `get_req_seats`, `is_accepted_on`, `get_driver`, `get_origin`, `get_destination`, `get_price`, `history_at`, `history_position`. (`history_length` já era `BEGIN`.)

---

## Passo 1 — Refinamento comportamental: `BlablacarR.ref`

**Papel:** aproximar a fachada do executável **sem** ainda partir o estado em componentes.

`REFINES Blablacar`. **Mesmas variáveis e inicialização.** Quase todas as mutações são cópia literal. Mudam só invariante (texto), `auto_accept_fitting`, `history_position` e o envelope das queries.

### 1.1 Invariante só com tipagem

| Abstrato (`Blablacar`) | Refinado (`BlablacarR`) |
|------------------------|-------------------------|
| Tipagem + todas as regras de negócio listadas no passo 0 | **Só** as linhas de tipagem (`users <: USERS`, funções, `hist : 1..history_len >-> trips`) |

**Por quê:** no B clássico, o refinamento continua obrigado a respeitar a abstrata (as execuções concretas ⊆ abstratas). No `.ref` o texto do invariante enxuga para tipagem; o foco do passo passa a ser *algoritmo determinado*. As regras de negócio não “somem” do sistema — a abstrata ainda as exige, e o corpo das operações (quase igual) continua a preservá-las.

### 1.2 `auto_accept_fitting`: `ANY` → `min`

**Mesmo significado de negócio** (aceitar um elegível; lotar/recusar iguais). Muda só **qual** elegível.

| | Abstrato | Refinado |
|---|----------|----------|
| Guarda | `#rq.(elegível)` — precisa existir alguém | Igual |
| Escolha | `ANY rq WHERE elegível` | `rq = min({ r \| elegível })` |
| Depois | aceita / ocupa / se lotou recusa outros | Igual |

Trecho no `.ref` (ideia):

```b
IF #rq.( … elegível … ) THEN
  LET rq, tt, others BE
    rq = min({ r | r : requests &
                      req_status(r) = pending &
                      trip_status(req_trip(r)) = open &
                      occupation(req_trip(r)) + req_seats(r) <= seats(req_trip(r)) }) &
    tt = req_trip(rq) &
    others = (req_trip~[{tt}] /\ req_status~[{pending}]) - {rq}
  IN
    /* mesmo efeito de accept: occupation++, accepted; se lotou → full + refused nos others */
  END
ELSE
  rr := failed
END
```

**Exemplo:** elegíveis `{r3, r7, r12}` → sempre `rq = r3`.  
`min` é uma das escolhas que o `ANY` abstrato já permitia ⇒ refinamento válido.

**Por quê:** programa real precisa de política fixa. Aqui a política é “menor id em `REQUESTS`” (carrier ordenável no Atelier-B).

**Pegadinha:** o `IF #rq.(…)` **precisa** ficar: `min({})` é indefinido. A guarda garante `S ≠ ∅` antes do `min`.

### 1.3 Queries: `PRE … THEN` → `BEGIN … END`

**O cálculo é o mesmo**; some só o contrato `PRE`.

| Abstrato | Refinado |
|----------|----------|
| `PRE tt : trips THEN nn := seats(tt) - occupation(tt) END` | `BEGIN nn := seats(tt) - occupation(tt) END` |
| `PRE uu : users THEN bb := verified(uu) END` | `BEGIN bb := verified(uu) END` |
| … (todas as queries listadas no passo 0) | mesmo padrão |

**Por quê:** na geração B→C, `PRE` não vira assert automático. A v2 trata validação na orquestração defensiva (`Blablacar_i` consulta `u_user_exists` / `t_trip_exists` / `r_request_exists` nos módulos antes de mutar). A fachada também exporta `user_exists` / `trip_exists` / `request_exists` (para a UI burra descobrir ids no carrier `1..MAX`). No `.ref` intermediário as queries ficam “diretas”, alinhadas ao que a implementação vai poder expressar.

**Atenção:** isso **não** significa que chamar `remaining_seats` com viagem inexistente virou comportamento definido e desejável na especificação original — a abstrata ainda tem o `PRE`. O refinamento assume o mesmo universo de uso; a prova liga os dois.

### 1.4 `history_position`: `ANY` → inversa

| | Abstrato | Refinado |
|---|----------|----------|
| Envelope | `PRE` (viagem finished e no hist) | `BEGIN` (sem PRE, como as outras queries) |
| Corpo | `ANY ii WHERE hist(ii) = tt THEN nn := ii` | `nn := hist~(tt)` |

`f~` é a relação inversa. Como `hist` é injetora de `1..history_len` em viagens, `hist~(tt)` é o **único** índice `ii` com `hist(ii) = tt`.

**Exemplo:** `hist = {1↦t10, 2↦t4, 3↦t8}` e `tt = t4` → `hist~(t4) = 2`.  
Mesmo resultado que o `ANY` encontraria, sem escolha.

**Por quê:** elimina não-determinismo e usa a propriedade já no invariante (`>->`).

### Resumo do passo 1

Ainda os **mesmos dados matemáticos**; comportamento **determinado** onde havia `ANY`; queries sem `PRE` explícito. Prepara a implementação.

---

## Passo 2 — Partir o estado: máquinas componente

**Papel:** `Blablacar_i` não guarda estado; **importa** peças com responsabilidade única.

| Componente | Estado (abstrato da peça) | Responsabilidade | Ops típicas |
|------------|---------------------------|------------------|-------------|
| `Users.mch` | `u_users`, `u_verified`, `u_score` | Cadastro / verificação / nota | `u_register`, `u_verify_user`, `u_is_verified` |
| `Trips.mch` | `t_trips`, motorista, locais, assentos, preço, status, ocupação | Ciclo de vida da viagem | `t_create_trip`, `add_occupation`, `set_ongoing` |
| `Requests.mch` | `r_requests`, viagem, passageiro, assentos, status | Pedidos | `create_request`, `set_accepted`, `refuse_pending_of_trip` |
| `History.mch` | `h_history_len`, `h_hist` | Histórico de finalizadas | `h_append`, `h_history_position` |

**Por quê fatiar?**

- Provas menores por módulo.
- Cada `_i` troca representação de um pedaço só.
- A fachada orquestra regras **cruzadas** (ex.: `request_ride` precisa Users **e** Trips **e** Requests).

**Nomes diferentes (`users` vs `u_users`, `register` vs `u_register`):** ver FAQ na visão geral — evita colisão no `IMPORTS` e deixa o gluing legível (`users = u_users`).

Na v2 **não** há `UsersR` / `TripsR` / …: cada peça vai `M → _i` direto. O único `.ref` intermediário da fachada é `BlablacarR` (havia `ANY` a remover).

---

## Passo 3 — Orquestração: `Blablacar_i.imp`

**Papel:** `REFINES BlablacarR`, `IMPORTS Users, Trips, Requests, History`.

### 3.1 Invariante de ligação (gluing)

Estado da fachada abstrata = estado das peças:

```text
users = u_users & verified = u_verified & score = u_score &
trips = t_trips & driver = t_driver & … &
requests = r_requests & … &
history_len = h_history_len & hist = h_hist
```

Sem variáveis concretas novas no topo: só delegação + checagens.

### 3.2 Mutações: da guarda monolítica à sequência

**Abstrato / R** (`request_ride`) — um `IF` grande olhando `users`, `trips`, `requests` e atualizando pedidos em paralelo.

**`_i`** — não lê as variáveis importadas direto na guarda; **chama queries** e depois a mutação:

```text
uex ← u_user_exists(uu)
tex ← t_trip_exists(tt)
rex ← r_request_exists(rq)
… ver, score, status, driver, seats, occupation, has_active_on …
IF tudo ok THEN rr ← create_request(rq, tt, uu, nn) ELSE rr := failed
```

**Por quê:** operação importada só pode ser chamada dentro da pré-condição dela. Consultar antes evita PO “chamada ilegal”. (Na fachada abstrata os nomes públicos são `user_exists` / `trip_exists` / `request_exists`; nos módulos ficam prefixados `u_` / `t_` / `r_` para não colidir no `IMPORTS`.)

### 3.3 `auto_accept_fitting` nas três camadas

| Camada | Como escolhe o pedido | Como aplica o efeito |
|--------|----------------------|----------------------|
| `Blablacar` | `ANY` (qualquer elegível) | Atribuições paralelas em `occupation` / `req_status` / `trip_status` |
| `BlablacarR` | `min({r \| elegível})` | Igual (ainda matemático) |
| `Blablacar_i` | `WHILE ii = 1..100`: se `ii` existe, está pending, viagem open e cabe → `rq := ii; found := TRUE` (para no primeiro = mínimo) | `add_occupation` + `set_accepted`; se ficou `full`, `refuse_pending_of_trip` |

O loop **implementa** `min`: varre ids em ordem crescente e pega o primeiro elegível.

```text
ii := 1; found := FALSE
WHILE ii ≤ 100 ∧ found = FALSE DO
  se r_request_exists(ii) e elegível então rq := ii; found := TRUE
  ii := ii + 1
END
IF found THEN aceitar rq … ELSE failed
```

`INVARIANT` / `VARIANT` do `WHILE` servem para o Atelier-B provar terminação e corretude parcial.

### 3.4 `history_position` na fachada e no History

| Camada | Forma |
|--------|--------|
| `Blablacar` | `ANY ii WHERE hist(ii) = tt` |
| `BlablacarR` | `nn := hist~(tt)` |
| `Blablacar_i` | só encaminha: `nn ← h_history_position(tt)` |
| `History_i` | `WHILE ii ≤ h_history_len`: se `h_arr(ii) = tt` então `nn := ii; found := TRUE` |

A inversa matemática vira **busca linear** no array do histórico.

---

## Passo 4 — Dados concretos: `*_i.imp`

**Papel:** trocar conjuntos/funções por arrays totalizados no carrier finito.

### 4.1 Padrão Users (Trips/Requests são análogos)

| Abstrato (`Users.mch`) | Concreto (`Users_i.imp`) | Ligação (gluing) |
|------------------------|--------------------------|------------------|
| `u_users <: USERS` | `u_flag : USERS --> BOOL` | `u_users = u_flag~[{TRUE}]` |
| `u_verified : u_users --> BOOL` | `u_verified_arr : USERS --> BOOL` | `u_verified = (u_users <| u_verified_arr)` |
| `u_score : u_users --> 0..5` | `u_score_arr : USERS --> 0..5` | idem com `u_score` |
| `uu : u_users` | `u_flag(uu) = TRUE` | pertinência → flag |
| `u_users := u_users ∪ {uu}` | `u_flag(uu) := TRUE` | união → escrever TRUE |
| `u_verified(uu)` | `u_verified_arr(uu)` | leitura no array |
| Init `u_users := {}` | `WHILE` zera flags/scores em todo o carrier | array total precisa de valor em cada índice |

**Exemplo `u_register`:**

- Abstrato: se `uu ∉ u_users` → `u_users ∪ {uu}`, `verified/score` com `<+`.
- Concreto: se `u_flag(uu) = FALSE` → `u_flag(uu) := TRUE` e escreve slots do array.

**Por quê:** C / tradutor B→C trabalha com tabelas indexadas, não com união de conjuntos.

### 4.2 History

| Abstrato | Concreto | Por quê |
|----------|----------|---------|
| `h_hist : 1..h_history_len >-> trips` | `h_arr` + `h_history_len` | sequência → vetor prefixado |
| `hist~(tt)` | `WHILE` até achar `tt` | inversa por varredura |

### 4.3 Contexto

`Blablacar_ctx` declara enumerados, carriers `1..N`, `user0`/`trip0`/`loc0`/`req0`; `Blablacar_ctx_i` fixa o mesmo em `VALUES` (Atelier-B exige; também habilita o C). Carriers são constantes inteiras — não conjuntos deferidos — para `min` tipar no `.ref`.

**`user0` / `req0` / … — por quê?** Nas `_i`, init de arrays totais e o índice do `WHILE` precisam de um valor tipado no carrier. O literal `1` é só `INTEGER`; o Atelier-B reclama (*INTEGER incompatible with TRIPS/USERS*). As constantes testemunho (`user0 : USERS & user0 = 1`, etc.), no estilo `ee0` do RobustFifo da aula, resolvem isso sem inventar “usuário especial” no domínio.

---

## Passo 5 — Interface C (`c/Main.c`)

Camada “burra”: lê entrada, chama a operação gerada, imprime `ok`/`failed`. Não reimplementa regras — exercita a fachada defensiva.

---

## Fio condutor: duas operações através de todas as camadas

### `auto_accept_fitting`

```text
Blablacar.mch     “existe elegível? então ACEITE ALGUM”
       ↓
BlablacarR.ref    “existe elegível? então ACEITE O MENOR id”
       ↓
Blablacar_i.imp   “for ii=1..100: ache o primeiro elegível; chame ops dos imports”
```

Efeito observável permitido: sempre um dos que a abstrata já permitia.

### `history_position`

```text
Blablacar.mch     PRE + ANY ii com hist(ii)=tt
       ↓
BlablacarR.ref    BEGIN + nn := hist~(tt)
       ↓
Blablacar_i.imp   delega h_history_position
       ↓
History_i.imp     WHILE no array até achar tt
```

---

## Tabela-resumo: de X para Y neste projeto

| Tema | Abstrato (X) | Refinamento / implementação (Y) | Motivo |
|------|--------------|----------------------------------|--------|
| Papel da fachada | Tudo em uma máquina | Spec → R (determinismo) → `_i` (orquestra) | Separar “o quê”, “qual escolha” e “onde mora o dado” |
| Estado | Um bloco de variáveis | Users / Trips / Requests / History | Módulos menores |
| Invariante no `.ref` | Tipagem + regras | Só tipagem | Regras na abstrata; R foca algoritmo |
| `auto_accept` | `ANY rq` | `min` → `WHILE` do menor id | Uma execução ⊆ spec |
| `history_position` | `ANY ii` | `hist~` → `WHILE` no array | Mesmo valor, forma calculável |
| Queries | `PRE … THEN` | `BEGIN …` (+ checks na `_i` nas mutações) | PRE não vira C |
| Conjuntos / funções | `<:`, `-->`, `<+` | flags/arrays | Representação gerável |
| Ligação | — | `users = u_users`, `u_users = u_flag~[{TRUE}]`, … | Concreto *significa* abstrato |
| `*R` nos componentes | (v1 tinha) | Ausentes na v2 | Menos artefatos; `M→_i` direto |

---

## Ordem sugerida de leitura dos arquivos

1. `Blablacar_ctx.mch` — vocabulário  
2. `Blablacar.mch` — regras + `ANY` / `PRE`  
3. `BlablacarR.ref` — só determinismo / queries (diff pequeno)  
4. `Users.mch` → `Users_i.imp` — gluing conjunto→array  
5. `Trips` / `Requests` / `History` (+ `_i`) — mesmo padrão  
6. `Blablacar_i.imp` — orquestração + `WHILE` do `auto_accept`  
7. `c/Main.c` — uso externo  

---

## O que *não* muda (de propósito)

- Nomes e parâmetros das operações da fachada.
- Significado observável: o concreto só realiza um **subconjunto** dos efeitos que a abstrata permitia.
- Retorno defensivo `ok` / `failed` nas mutações.
- Corpo das mutações “normais” entre `.mch` e `.ref` (o salto grande delas é no `_i`, por causa dos `IMPORTS`).

Se algo no concreto fosse impossível na abstrata, o refinamento estaria errado — as obrigações de prova do Atelier-B existem para barrar isso.
