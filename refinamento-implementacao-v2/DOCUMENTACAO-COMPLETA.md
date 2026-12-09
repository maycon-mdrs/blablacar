# Documentação completa — Blablacar (refinamento-implementacao-v2)

Documento **único e autocontido**. Não depende de outros `.md`. Pode ser redundante de propósito: o mesmo conceito volta a aparecer quando ajuda quem está começando no método B.

**Pasta documentada:** `refinamento-implementacao-v2/`  
**Objetivo da entrega:** especificar um BlaBlaCar simplificado em B, refinar, implementar e exercitar via C + UI “burra”.

---

## Sumário

1. [O que é este projeto (visão de negócio)](#1-o-que-é-este-projeto-visão-de-negócio)
2. [Método B em português claro](#2-método-b-em-português-claro)
3. [Glossário de símbolos B usados aqui](#3-glossário-de-símbolos-b-usados-aqui)
4. [Mapa de arquivos e arquitetura da v2](#4-mapa-de-arquivos-e-arquitetura-da-v2)
5. [Camada 0 — contexto `Blablacar_ctx`](#5-camada-0--contexto-blablacar_ctx)
6. [Camada 1 — máquina abstrata `Blablacar`](#6-camada-1--máquina-abstrata-blablacar)
7. [Ciclos de vida (status) com diagramas](#7-ciclos-de-vida-status-com-diagramas)
8. [Todas as operações da fachada (catálogo)](#8-todas-as-operações-da-fachada-catálogo)
9. [Camada 2 — refinamento `BlablacarR`](#9-camada-2--refinamento-blablacarr)
10. [Camada 3 — componentes Users / Trips / Requests / History](#10-camada-3--componentes-users--trips--requests--history)
11. [Camada 4 — orquestração `Blablacar_i`](#11-camada-4--orquestração-blablacar_i)
12. [Camada 5 — implementações concretas `*_i`](#12-camada-5--implementações-concretas-_i)
13. [Camada 6 — código C, stub, bridge e UI](#13-camada-6--código-c-stub-bridge-e-ui)
14. [Dois fios condutores atravessando todas as camadas](#14-dois-fios-condutores-atravessando-todas-as-camadas)
15. [Interface burra e programação defensiva](#15-interface-burra-e-programação-defensiva)
16. [Como validar (ProB, Atelier-B, C, UI)](#16-como-validar-prob-atelier-b-c-ui)
17. [Decisões de desenho da v2](#17-decisões-de-desenho-da-v2)
18. [Tabela-resumo final e ordem de leitura](#18-tabela-resumo-final-e-ordem-de-leitura)

---

## 1. O que é este projeto (visão de negócio)

Modelamos um **sistema de caronas** (estilo BlaBlaCar) com:

| Entidade | Ideia |
|----------|--------|
| **Usuário** | Pessoa cadastrada; pode ser verificada; tem nota (`score`) de 0 a 5 |
| **Viagem** | Anúncio de carona: motorista, origem, destino, assentos, preço, status, ocupação |
| **Pedido** | Passageiro pede N assentos numa viagem; status do pedido muda conforme o motorista aceita/recusa etc. |
| **Histórico** | Lista ordenada das viagens que terminaram (`finished`) |

Fluxo feliz típico:

```mermaid
flowchart LR
  A[Cadastrar usuários] --> B[Verificar usuários]
  B --> C[Motorista cria viagem]
  C --> D[Passageiro pede carona]
  D --> E[Motorista aceita]
  E --> F[Motorista inicia viagem]
  F --> G[Motorista conclui]
  G --> H[Viagem entra no histórico]
```

Tudo isso é especificado **matematicamente** em B, depois refinado até virar código executável. A interface (tela ou CLI) **não decide** se a ação é válida: ela só chama a operação e mostra `ok` ou `failed`.

---

## 2. Método B em português claro

### 2.1 Ideia central

No método B **não** escrevemos o programa de uma vez. Construímos uma **cadeia**:

```mermaid
flowchart TB
  M["MACHINE<br/>diz O QUÊ o sistema faz<br/>(conjuntos, funções, ANY)"]
  R["REFINEMENT<br/>toma decisões de projeto<br/>(menos não-determinismo)"]
  I["IMPLEMENTATION<br/>diz COMO, de forma traduzível<br/>(arrays, IF, WHILE, chamadas)"]
  C["Código C<br/>executável"]

  M -->|REFINES| R
  R -->|REFINES| I
  I -->|Translate Atelier-B| C
```

Cada seta gera **obrigações de prova** (POs): o nível de baixo deve se comportar, do ponto de vista do usuário externo, como o nível de cima. O usuário só vê a **interface** (nome da operação, parâmetros, resultado). Ele não pode “sentir” que por dentro o conjunto virou array.

**Lembrete (vai aparecer de novo):** refinar = **restringir** o que a abstrata já permitia. Não inventar comportamento novo que a abstrata proibia.

### 2.2 Vocabulário mínimo (repetido de propósito)

| Termo | Significado simples |
|-------|---------------------|
| **MACHINE** | Especificação: *o quê*. Matemática (conjuntos, relações, funções). |
| **REFINEMENT** | Passo intermediário: decisões (fecha `ANY`, pode mudar dados). Ainda pode ser abstrato. |
| **IMPLEMENTATION** | Último refinamento: só construtores traduzíveis (`:=`, `;`, `IF`, `WHILE`, `VAR`, chamadas). |
| **Invariante** | Propriedades que **sempre** devem valer sobre o estado. |
| **Invariante de ligação (gluing)** | Diz como o estado concreto *representa* o abstrato (ex.: `users = u_users`). |
| **Não-determinismo** | Spec deixa várias escolhas válidas (`ANY`). No refinamento escolhemos *uma* política. |
| **Programação defensiva** | Em vez de `PRE` que “explode” fora da condição, a op devolve `ok`/`failed`. |
| **SEES** | Enxergar conjuntos/constantes de outra máquina (aqui: `Blablacar_ctx`). |
| **IMPORTS** | Na implementação: trazer máquinas menores e usá-las **só via operações**. |
| **CONCRETE_VARIABLES** | Variáveis concretas (arrays, inteiros) permitidas em implementações. |
| **VALUES** | Na `_i` do contexto: concretiza constantes (`USERS = 1..20`, `user0 = 1`, …) para o tradutor B→C. |
| **PRE** | Contrato / tipagem de parâmetros. Fora do `PRE` a chamada é ilegal (não é `failed`). |
| **REPORT** | Tipo `{ok, failed}` das mutações defensivas. |
| **user0 / trip0 / …** | Constantes testemunho tipadas (`user0 : USERS & user0 = 1`). Evitam literal `1` “cru” nos loops das `_i`. |

### 2.3 Por que não pular direto para IMPLEMENTATION?

A distância entre a MACHINE (matemática com `ANY`) e o C (arrays e loops) é grande. Um REFINEMENT no meio **quebra** a distância em passos menores e deixa as provas gerenciáveis.

Na nossa v2:

- No **topo** (`Blablacar → BlablacarR`): principalmente tira `ANY`.
- Nos **componentes** (`Users → Users_i`, etc.): principalmente troca conjuntos/funções por arrays.
- No **`Blablacar_i`**: parte o estado (`IMPORTS`) e orquestra as peças.

### 2.4 MACHINE vs REFINEMENT vs IMPLEMENTATION — o que cada um pode

| | MACHINE | REFINEMENT | IMPLEMENTATION |
|--|---------|------------|----------------|
| Diz o quê | Sim | Sim (mais restrito) | Sim (ainda mais restrito) |
| Pode ter `ANY` | Sim | Preferível reduzir | Não (precisa determinismo) |
| Pode ter conjuntos matemáticos | Sim | Sim | Não (vira arrays etc.) |
| Pode ter `WHILE` | Raro / não típico | Possível | Sim (com INVARIANT + VARIANT) |
| Pode `IMPORTS` | Não | Não | Sim |
| Gera C direto | Não | Não | Sim (após Translate) |

---

## 3. Glossário de símbolos B usados aqui

Leia esta seção como “dicionário de bolso”. Os mesmos símbolos voltam nos trechos das máquinas.

| Símbolo / escrita | Como ler | Exemplo no projeto |
|-------------------|----------|---------------------|
| `x : S` | x pertence a S | `uu : USERS` |
| `x /: S` | x não pertence a S | `uu /: users` |
| `S <: T` | S é subconjunto de T | `users <: USERS` |
| `S \/ {x}` | união (adicionar x) | `users := users \/ {uu}` |
| `S /\ T` | interseção | pedidos pending **e** da viagem |
| `A --> B` | função **total** de A em B | `verified : users --> BOOL` |
| `A >-> B` | função **injetora** (1–1) | `hist : 1..history_len >-> trips` |
| `x \|-> y` | par (x mapeia para y) | `uu \|-> TRUE` |
| `f <+ {x \|-> y}` | sobrescreve/atualiza f em x | `verified <+ {uu \|-> TRUE}` |
| `f(x)` | aplicação da função | `driver(tt)` |
| `dom(f)`, `ran(f)` | domínio / imagem de f | `tt : ran(hist)` |
| `f~` | relação inversa de f | `hist~(tt)` = índice de tt |
| `S <| f` | restringe domínio de f a S | `u_users <| u_verified_arr` |
| `f~[{v}]` | pré-imagem: quem mapeia para v | `req_status~[{pending}]` |
| `S * {v}` | produto: todos de S ligados a v | `others * {refused}` |
| `card(S)` | cardinalidade | (menos usado na v2) |
| `#x.(P)` | existe x tal que P | “existe pedido elegível?” |
| `!x.(P => Q)` | para todo x, se P então Q | regras do invariante |
| `xx <-- op(a)` | operação com saída xx | `rr <-- register(uu)` |
| `x := E \|\| y := F` | substituição **paralela** (simultânea) | vários campos de uma vez |
| `x := E ; y := F` | sequência (só em implementação típica) | orquestração em `_i` |
| `PRE P THEN … END` | só legal se P | queries abstratas |
| `IF G THEN … ELSE … END` | se G então … senão … | mutações defensivas |
| `ANY x WHERE P THEN …` | escolha **qualquer** x com P | `auto_accept` abstrato |
| `LET x BE x = E IN …` | nomeia E como x | `tt = req_trip(rq)` |
| `BEGIN … END` | bloco sem PRE | queries no `.ref` |
| `min(S)` | menor elemento de S (S ≠ ∅) | política do `.ref` |

### 3.1 Função total vs parcial (pegadinha clássica)

- Na abstrata: `score : users --> 0..5` é total **só no subconjunto** `users` (quem está cadastrado).
- No concreto: `u_score_arr : USERS --> 0..5` é total no **carrier inteiro** `1..20`. Fora dos cadastrados o valor é “lixo controlado”; a ligação ignora com `<|`:

```text
u_score = (u_users <| u_score_arr)
```

Leitura: “o score abstrato é o array concreto **restringido** às pessoas que existem”.

### 3.2 Conjunto → flag (padrão da v2)

```text
Abstrato:  uu : u_users          Concreto:  u_flag(uu) = TRUE
Abstrato:  u_users \/ {uu}       Concreto:  u_flag(uu) := TRUE
Ligação:   u_users = u_flag~[{TRUE}]
```

`u_flag~[{TRUE}]` = “todos os índices cujo flag é TRUE” = o conjunto abstrato.

---

## 4. Mapa de arquivos e arquitetura da v2

### 4.1 Árvore lógica

```mermaid
flowchart TB
  CTX[Blablacar_ctx.mch]
  CTXi[Blablacar_ctx_i.imp]

  BC[Blablacar.mch]
  BCR[BlablacarR.ref]
  BCi[Blablacar_i.imp]

  U[Users.mch]
  T[Trips.mch]
  R[Requests.mch]
  H[History.mch]

  Ui[Users_i.imp]
  Ti[Trips_i.imp]
  Ri[Requests_i.imp]
  Hi[History_i.imp]

  C[c/Main.c + UI]

  CTX --> CTXi
  CTX -.-> BC
  CTX -.-> BCR
  CTX -.-> BCi
  CTX -.-> U
  CTX -.-> T
  CTX -.-> R
  CTX -.-> H

  BC -->|REFINES| BCR
  BCR -->|REFINES| BCi
  BCi -->|IMPORTS| U
  BCi -->|IMPORTS| T
  BCi -->|IMPORTS| R
  BCi -->|IMPORTS| H

  U -->|REFINES| Ui
  T -->|REFINES| Ti
  R -->|REFINES| Ri
  H -->|REFINES| Hi

  BCi -.->|Translate / stub| C
```

Há **duas histórias em paralelo**:

1. **Fachada** (sistema completo visto de fora): `Blablacar → BlablacarR → Blablacar_i`
2. **Componentes** (pedaços do estado): cada um `M → _i` **sem** `*R` intermediário nesta v2

### 4.2 Lista de arquivos B

| Arquivo | Papel |
|---------|--------|
| `Blablacar_ctx.mch` | Dicionário: enumerados, carriers `1..N`, `user0`/`trip0`/… |
| `Blablacar_ctx_i.imp` | `VALUES` espelhando as constantes (obrigatório no Atelier-B) |
| `Blablacar.mch` | Spec completa: estado + regras + ops (pode `ANY`) |
| `BlablacarR.ref` | Mesma fachada; `ANY`→`min`/`~`; queries sem PRE de negócio |
| `Blablacar_i.imp` | Orquestra IMPORTS; gluing; sem estado próprio |
| `Users.mch` / `Users_i.imp` | Cadastro / verificação / score |
| `Trips.mch` / `Trips_i.imp` | Viagens e ocupação |
| `Requests.mch` / `Requests_i.imp` | Pedidos |
| `History.mch` / `History_i.imp` | Histórico de finalizadas |

### 4.3 Arquivos C / UI

| Arquivo | Papel |
|---------|--------|
| `c/Main.c` | CLI burra: chama só `Blablacar.h` |
| `c/generated/stub/*` | Stub de desenvolvimento (não é Translate) |
| `c/bridge/server.py` | HTTP → processo CLI |
| `c/ui/index.html`, `product.js`, `styles.css` | UI burra de demonstração |
| `c/build.ps1` | Compila stub ou C gerado |

### 4.4 O que a v2 *não* tem (em relação à v1)

A v1 tinha `UsersR`, `TripsR`, `RequestsR`, `HistoryR`. A v2 **corta** esses `*R` dos componentes: cada peça vai direto `M → _i`. O único refinamento intermediário da fachada continua sendo `BlablacarR` (havia `ANY` a remover).

### 4.5 Ordem de verificação no Atelier-B

```mermaid
flowchart LR
  A[1. ctx / ctx_i] --> B[2. Users→Users_i]
  B --> C[3. Trips→Trips_i]
  C --> D[4. Requests→Requests_i]
  D --> E[5. History→History_i]
  E --> F[6. Blablacar→R→_i]
```

Os módulos entram **antes** do `Blablacar_i` porque a fachada `_i` **importa** as máquinas abstratas dos módulos, e a geração de C precisa das `_i` dos módulos.

**Pegadinha didática:** o `BlablacarR.ref` **não** é “cortado” em quatro `.mch`. O `.ref` continua monolítico. Os módulos são máquinas **novas** com fatias do estado; o `Blablacar_i` é a ponte (`REFINES BlablacarR` + `IMPORTS` + gluing).

---

## 5. Camada 0 — contexto `Blablacar_ctx`

Antes da máquina de negócio existe o **contexto**: conjuntos e constantes compartilhados. Quase tudo no projeto faz `SEES Blablacar_ctx`.

### 5.1 Conteúdo

**Enumerados** (valores nomeados em `SETS`):

```text
TRIP_STATUS = {open, full, ongoing, finished, cancelled}
REQ_STATUS  = {pending, accepted, refused, cancelled_req}
REPORT      = {ok, failed}
```

**Carriers como constantes inteiras** (já fixados no `PROPERTIES` da abstrata):

| Constante | Valor | Por quê assim |
|-----------|-------|----------------|
| `USERS` | `1..20` | IDs numéricos; `min` / `<=` / loops tipam no Atelier-B |
| `TRIPS` | `1..50` | idem |
| `LOCATIONS` | `1..30` | idem |
| `REQUESTS` | `1..100` | idem — necessário para `min(...)` em `BlablacarR` / `Requests` |

Não usamos `SETS USERS;` (conjunto **deferido**): o operador `min` do Atelier-B exige conjunto de **inteiros**. Com carrier deferido, `min(requests)` gera erro de tipo (`POW(REQUESTS)`). Fixar `REQUESTS = 1..100` na abstrata resolve isso e alinha o `.ref` (`ANY` → `min`) com as `_i` (loops `ii := 1..N`).

**Outras constantes:**

| Constante | Valor | Significado |
|-----------|-------|-------------|
| `min_score` | `0` | Nota mínima para pedir carona |
| `max_seats` | `8` | Máximo de assentos numa viagem |
| `max_hist` | `50` | Capacidade do histórico |
| `user0` | `1` | Testemunho tipado em `USERS` (init/loops nas `_i`) |
| `trip0` | `1` | Idem em `TRIPS` |
| `loc0` | `1` | Idem em `LOCATIONS` |
| `req0` | `1` | Idem em `REQUESTS` |

#### Por que `user0`, `trip0`, `loc0`, `req0`?

Nas implementações, arrays como `t_driver_arr : TRIPS --> USERS` e `h_arr : 1..max_hist --> TRIPS` precisam de um valor **inicial** em cada célula (array total). O reflexo natural é escrever o literal `1`:

```text
t_driver_arr(ii) := 1;     /* ERRADO no type-check */
h_arr(ii) := 1;            /* ERRADO */
ii := 1;                   /* ii vira INTEGER; indexar USERS --> … falha */
```

No Atelier-B, o literal `1` tem tipo **`INTEGER`**, não `USERS` / `TRIPS` / `LOCATIONS` / `REQUESTS`. Daí mensagens do tipo:

- *Left hand side and right hand side of `h_arr(ii):=1` have incompatible types*
- *Type TRIPS is incompatible with type INTEGER*
- *The type INTEGER of the indexes is not compatible with the type USERS of the array*

A solução é a mesma do exemplo do curso (**RobustFifo** / `ee0 : ELEM`): declarar no contexto uma constante **já tipada** no carrier e igual a `1`:

```text
PROPERTIES
  user0 : USERS & user0 = 1 &
  trip0 : TRIPS & trip0 = 1 &
  loc0  : LOCATIONS & loc0 = 1 &
  req0  : REQUESTS & req0 = 1
```

Uso típico nas `_i`:

```text
ii := user0;                 /* ii : USERS */
t_driver_arr(ii) := user0; /* valor : USERS */
h_arr(ii) := trip0;          /* valor : TRIPS */
ii := req0;                  /* varre REQUESTS */
```

Não é “usuário especial do sistema”: é só um **testemunho tipado** para o type-checker e para preencher arrays antes de qualquer cadastro real. O valor `1` continua sendo o primeiro id do carrier; o que muda é a **etiqueta de tipo**.

### 5.2 Implementação do contexto (`Blablacar_ctx_i`)

Mesmo com igualdades no `PROPERTIES`, o Atelier-B exige `VALUES` na implementação do contexto:

```text
VALUES
  USERS = 1..20;
  TRIPS = 1..50;
  LOCATIONS = 1..30;
  REQUESTS = 1..100;
  min_score = 0;
  max_seats = 8;
  max_hist = 50;
  user0 = 1;
  trip0 = 1;
  loc0 = 1;
  req0 = 1
```

Sem essa cláusula, o type-check de `Blablacar_ctx_i` falha (“constants have not been valued”).

**Lembrete:** ids no sistema concreto são números (`usuário 1`, `viagem 3`, …). Na UI e no stub, muitas vezes se usa um teto menor (ex.: varredura `1..32`) só para descobrir quem existe.

---

## 6. Camada 1 — máquina abstrata `Blablacar`

**Papel:** contrato do sistema. Estado + invariante + operações. Ainda fala em matemática. Ainda pode ter `ANY`.

Arquivo: `Blablacar.mch`  
Cláusula: `SEES Blablacar_ctx`

### 6.1 Estado (todas as variáveis)

| Grupo | Variáveis | Ideia |
|-------|-----------|--------|
| Usuários | `users`, `verified`, `score` | Quem existe; se verificado; nota 0..5 |
| Viagens | `trips`, `driver`, `origin`, `destination`, `seats`, `price`, `trip_status`, `occupation` | Anúncio + ocupação atual |
| Pedidos | `requests`, `req_trip`, `req_passenger`, `req_seats`, `req_status` | Pedido de assentos numa viagem |
| Histórico | `history_len`, `hist` | Sequência injetora das viagens `finished` |

Inicialização: tudo vazio / `history_len := 0`.

### 6.2 Tipagem no invariante (primeira camada)

Exemplos (não é a lista completa tipada linha a linha, mas a ideia):

```text
users <: USERS
verified : users --> BOOL
score : users --> 0..5
trips <: TRIPS
driver : trips --> users
…
hist : 1..history_len >-> trips
```

Leitura de `hist : 1..history_len >-> trips`:

- domínio = `{1, 2, …, history_len}`;
- cada posição aponta para **uma** viagem;
- **injetora**: nenhuma viagem aparece duas vezes no histórico.

### 6.3 Regras de negócio no invariante (segunda camada)

Além dos tipos, a abstrata exige (entre outras):

1. **Origem ≠ destino** em toda viagem.
2. **Passageiro ≠ motorista** da viagem do pedido.
3. **Assentos do pedido ≤ assentos da viagem**.
4. **Ocupação ≤ assentos**.
5. Se status `open` ⇒ ainda há vaga (`occupation < seats`).
6. Se status `full` ⇒ lotado (`occupation = seats`).
7. No máximo **um** pedido `pending`/`accepted` por par (passageiro, viagem).
8. Viagem `ongoing` / `finished` / `cancelled` **não** tem pedido `pending`.
9. Tudo que está em `hist` tem status `finished`.

**Lembrete:** essas regras **não desaparecem** nas camadas seguintes. Ou continuam escritas, ou passam a ser garantidas pela composição dos componentes + invariante de ligação + corpos das operações.

### 6.4 Estilo das operações na abstrata

| Tipo | Forma | Exemplos |
|------|-------|----------|
| Mutação defensiva | `PRE` tipagem + `IF` guarda → `ok`/`failed` | `register`, `create_trip`, `accept_request` |
| Query com contrato | `PRE P THEN resultado END` | `remaining_seats`, `get_driver` |
| Escolha livre | `ANY x WHERE P THEN …` | `auto_accept_fitting`, `history_position` |

**Atelier-B:** todo parâmetro de operação precisa ser tipado no `PRE`. O `IF` **não** tipa. Padrão do curso (RobustFifo):

```b
rr <-- register(uu) =
  PRE
    uu : USERS            /* tipagem do parâmetro */
  THEN
    IF uu /: users THEN   /* regra de negócio → ok/failed */
      rr := ok || …
    ELSE
      rr := failed
    END
  END
```

Sem o `PRE` de tipagem, o type-check explode em cascata (`Parameter uu has not been typed`, `verified(uu) has no type`, centenas de erros).

### 6.5 Por que a defensiva já está na MACHINE (e não só no `.ref`)

No B clássico, refinar restringe o que a abstrata já permitia. Se a abstrata tivesse `register(uu)` com `PRE` forte **sem** saída, e o `.ref` inventasse `rr <-- register` + `ELSE failed`, o passo deixaria de ser “mesma op, mais determinada”: apareceria um retorno novo e a chamada inválida deixaria de ser ilegal (`PRE`) para virar execução legal com `failed`. Isso quebra o contrato de refinamento.

Por isso as assinaturas defensivas fecham **já na abstrata**. No `BlablacarR`, a maioria das mutações é **cópia idêntica** (mesmo `PRE` de tipagem + `IF`). O `.ref` só mexe de verdade em `auto_accept_fitting`, `history_position` e no envelope das queries (`PRE` de negócio → `BEGIN`, tipagem herdada da abstrata).

Há ainda o motivo de implementação: `PRE` **não** é traduzido para C. A `Main.c` burra precisa poder chamar sempre e ler `ok`/`failed`.

### 6.6 Queries com PRE — o que significam

Exemplo:

```b
nn <-- remaining_seats(tt) =
  PRE
    tt : trips
  THEN
    nn := seats(tt) - occupation(tt)
  END
```

`PRE` = contrato: o chamador **só pode** chamar se `tt` for viagem existente. Se chamar fora disso, a operação é **ilegal** (não é um `IF` que devolve `failed`).

Lista de queries com PRE na abstrata: `remaining_seats`, `user_exists`, `trip_exists`, `request_exists`, `is_verified`, `user_score`, `get_trip_status`, `get_req_status`, `get_req_seats`, `is_accepted_on`, `get_driver`, `get_origin`, `get_destination`, `get_price`, `history_at`, `history_position`.  
(`history_length` já era `BEGIN`.)

---

## 7. Ciclos de vida (status) com diagramas

### 7.1 Status de viagem (`TRIP_STATUS`)

```mermaid
stateDiagram-v2
  [*] --> open: create_trip
  open --> full: accept / auto_accept enche
  full --> open: cancel_request de accepted
  open --> cancelled: cancel_trip
  full --> cancelled: cancel_trip
  open --> ongoing: start_trip
  full --> ongoing: start_trip
  ongoing --> finished: finish_trip
  finished --> [*]
  cancelled --> [*]
```

| Status | Significado |
|--------|-------------|
| `open` | Aceitando pedidos; ainda há vaga |
| `full` | Lotada (`occupation = seats`); não aceita novos pedidos “que caibam” no sentido de open |
| `ongoing` | Em andamento; pendings foram recusados ao iniciar |
| `finished` | Concluída; entra no histórico |
| `cancelled` | Cancelada pelo motorista |

### 7.2 Status de pedido (`REQ_STATUS`)

```mermaid
stateDiagram-v2
  [*] --> pending: request_ride
  pending --> accepted: accept / auto_accept
  pending --> refused: refuse / lotou / start_trip
  pending --> cancelled_req: cancel_request / cancel_trip
  accepted --> cancelled_req: cancel_request / cancel_trip
  accepted --> [*]
  refused --> [*]
  cancelled_req --> [*]
```

| Status | Significado |
|--------|-------------|
| `pending` | Aguardando resposta do motorista |
| `accepted` | Aceito; ocupa assentos |
| `refused` | Recusado (manual, ou automático ao lotar / iniciar) |
| `cancelled_req` | Cancelado (pelo passageiro ou junto com a viagem) |

### 7.3 Quem pode fazer o quê (regra de papéis)

A UI **mostra** as ações; a máquina **recusa** com `failed` se o papel estiver errado:

| Operação | Quem precisa ser |
|----------|------------------|
| `accept_request` / `refuse_request` | Motorista da viagem do pedido |
| `cancel_request` | Passageiro do pedido |
| `cancel_trip` / `start_trip` / `finish_trip` | Motorista da viagem |
| `create_trip` | Motorista verificado |
| `request_ride` | Passageiro verificado, ≠ motorista, score ≥ min |

---

## 8. Todas as operações da fachada (catálogo)

### 8.1 Mutações (devolvem `REPORT`)

| Operação | Entradas | Sucesso (ideia) | Falha típica |
|----------|----------|-----------------|--------------|
| `register(uu)` | id usuário | cadastra com verified=FALSE, score=0 | já existe / fora de USERS |
| `verify_user(uu)` | id | marca verified=TRUE | não existe / já verificado |
| `set_score(uu, nn)` | id, nota 0..5 | atualiza score | usuário inválido / nota fora |
| `create_trip(tt, dd, oo, dest, nn, pp)` | viagem, motorista, origem, destino, assentos, preço | cria viagem `open`, occupation=0 | id usado, motorista não verificado, origem=destino, … |
| `request_ride(rq, tt, uu, nn)` | pedido, viagem, passageiro, assentos | cria pedido `pending` | viagem não open, não verificado, é motorista, já tem ativo, … |
| `accept_request(rq, uu)` | pedido, quem age | aceita; sobe occupation; se lotou → `full` + recusa outros pending | não é motorista, não pending, não cabe, … |
| `refuse_request(rq, uu)` | pedido, quem age | `refused` | não é motorista / não pending |
| `auto_accept_fitting` | — | aceita **um** elegível (política depende da camada) | não há elegível |
| `cancel_request(rq, uu)` | pedido, quem age | cancela; se era accepted, libera vagas e volta `open` | não é passageiro / status ruim / viagem já andando |
| `cancel_trip(tt, uu)` | viagem, quem age | viagem `cancelled`; ativos → `cancelled_req`; occupation=0 | não é motorista / status ruim |
| `start_trip(tt, uu)` | viagem, quem age | `ongoing`; pendings → `refused` | não é motorista / occupation=0 / status ruim |
| `finish_trip(tt, uu)` | viagem, quem age | `finished`; append no histórico | não ongoing / histórico cheio / não motorista |

### 8.2 Queries (devolvem valor)

| Operação | Devolve | Ideia |
|----------|---------|--------|
| `remaining_seats(tt)` | NAT | `seats - occupation` |
| `user_exists(uu)` | BOOL | descoberta de ids (UI) |
| `trip_exists(tt)` | BOOL | idem |
| `request_exists(rq)` | BOOL | idem |
| `is_verified(uu)` | BOOL | |
| `user_score(uu)` | 0..5 | |
| `get_trip_status(tt)` | TRIP_STATUS | |
| `get_req_status(rq)` | REQ_STATUS | |
| `get_req_seats(rq)` | NAT | |
| `is_accepted_on(tt, uu)` | BOOL | passageiro tem accepted na viagem? |
| `get_driver` / `get_origin` / `get_destination` / `get_price` | ids / NAT | atributos da viagem |
| `history_length` | NAT | tamanho do histórico |
| `history_at(ii)` | viagem | viagem na posição ii |
| `history_position(tt)` | índice | posição de tt no histórico |

### 8.3 `accept_request` em detalhe (efeito cruzado)

Quando o motorista aceita um pedido `pending` e a viagem está `open` e cabe:

1. `occupation` sobe de `req_seats(rq)`.
2. Pedido vira `accepted`.
3. **Se encheu exatamente** (`occupation + req_seats = seats`):
   - viagem → `full`;
   - **outros** pending da mesma viagem → `refused`.
4. Senão: só aceita aquele pedido (viagem continua `open`).

Isso aparece na abstrata com um `LET` que calcula `others` (pending da mesma viagem, menos o atual) e usa `others * {refused}`.

### 8.4 `auto_accept_fitting` na abstrata

Aceita **automaticamente um** pedido que:

- está `pending`;
- a viagem dele está `open`;
- `occupation + req_seats ≤ seats`.

**Como escolhe na abstrata:** `ANY` — qualquer elegível serve.

```text
Exemplo: elegíveis {r3, r7, r12}.
A abstrata permite aceitar r3 OU r7 OU r12.
Todas as execuções são corretas; a spec não fixa qual.
```

Se não há elegível → `failed`.

### 8.5 `history_position` na abstrata

Dada viagem `tt` finished e em `ran(hist)`, devolve o índice `ii` com `hist(ii) = tt`. Escrita com `ANY ii WHERE …` — embora a injeção garanta unicidade, a sintaxe ainda é não-determinística.

---

## 9. Camada 2 — refinamento `BlablacarR`

Arquivo: `BlablacarR.ref`  
`REFINES Blablacar`  
`SEES Blablacar_ctx`

### 9.1 O que **manteve** (quase tudo)

| Aspecto | Situação |
|---------|----------|
| Lista de variáveis | Igual |
| Inicialização | Igual |
| Assinatura das ops | Igual |
| Corpo da maioria das mutações | Igual (cópia) |
| `SEES Blablacar_ctx` | Igual |

Neste passo **não** houve refinamento de dados (não trocamos conjunto por array). Foi sobretudo **refinamento de não-determinismo** + limpeza de forma.

### 9.2 O que **mudou**

#### A) Invariante só com tipagem

No `.ref`, o texto do invariante fica só nas linhas de tipagem. As regras longas de negócio não são reescritas aqui.

**Por quê:** o refinamento continua obrigado a respeitar a abstrata. O foco do passo passa a ser algoritmo determinado. As regras não “somem” do sistema — a abstrata ainda as exige, e o corpo das operações (quase igual) continua a preservá-las.

#### B) `auto_accept_fitting`: `ANY` → `min`

| | Abstrato | Refinado |
|---|----------|----------|
| Guarda | `#rq.(elegível)` | Igual |
| Escolha | `ANY rq WHERE elegível` | `rq = min({ r \| elegível })` |
| Depois | aceita / ocupa / se lotou recusa outros | Igual |

```text
Elegíveis {r3, r7, r12} → sempre rq = r3.
min é uma das escolhas que o ANY já permitia ⇒ refinamento válido.
```

**Pegadinha:** o `IF #rq.(…)` **precisa** ficar: `min({})` é indefinido. A guarda garante conjunto não vazio.

#### C) Queries: `PRE … THEN` → `BEGIN … END`

O **cálculo** é o mesmo; some só o contrato `PRE` no texto do `.ref`.

**Por quê:** na geração B→C, `PRE` não vira assert automático. A v2 trata validação na orquestração defensiva do `_i` (consulta `*_exists` antes de mutar).

#### D) `history_position`: `ANY` → inversa

| | Abstrato | Refinado |
|---|----------|----------|
| Envelope | `PRE` | `BEGIN` |
| Corpo | `ANY ii WHERE hist(ii)=tt` | `nn := hist~(tt)` |

Como `hist` é injetora, `hist~(tt)` é o **único** índice.

### 9.3 Resumo do passo R

```mermaid
flowchart LR
  A[Mesmos dados matemáticos] --> B[Comportamento determinado onde havia ANY]
  B --> C[Queries sem PRE explícito]
  C --> D[Prepara a implementação]
```

---

## 10. Camada 3 — componentes Users / Trips / Requests / History

**Papel:** o `Blablacar_i` não guarda estado; **importa** peças com responsabilidade única.

### 10.1 Por que fatiar?

- Provas menores por módulo.
- Cada `_i` troca representação de um pedaço só.
- A fachada orquestra regras **cruzadas** (ex.: `request_ride` precisa Users **e** Trips **e** Requests).

### 10.2 Por que nomes diferentes (`users` vs `u_users`)?

No `Blablacar_i`, variáveis abstratas da fachada e variáveis importadas aparecem **no mesmo** invariante de ligação:

```text
users = u_users & trips = t_trips & …
```

Se o módulo também se chamasse `users`, haveria **colisão de nomes** no Atelier-B. Por isso o prefixo (`u_`, `t_`, `r_`, `h_`). O resto do nome espelha a fachada de propósito, para o gluing ficar legível.

O mesmo vale para ops: `register` (API externa) vs `u_register` (módulo).

### 10.3 `Users.mch`

| Item | Conteúdo |
|------|----------|
| Variáveis | `u_users`, `u_verified`, `u_score` |
| Mutações | `u_register`, `u_verify_user`, `u_set_score` |
| Queries | `u_is_verified`, `u_user_score`, `u_user_exists` |

Invariante simples: tipagem do cadastro. **Não** sabe de viagens.

### 10.4 `Trips.mch`

| Item | Conteúdo |
|------|----------|
| Variáveis | `t_trips`, `t_driver`, `t_origin`, `t_destination`, `t_seats`, `t_price`, `t_trip_status`, `t_occupation` |
| Criação | `t_create_trip` (não exige “verificado” — isso fica na orquestração da fachada) |
| Ocupação | `add_occupation`, `release_occupation`, `clear_occupation` |
| Status | `set_ongoing`, `set_finished` |
| Queries | remaining seats, status, driver, origin, destination, price, seats, occupation, exists |

Regras locais no invariante: origem ≠ destino; occupation ≤ seats; open ⇒ há vaga; full ⇒ lotado.

### 10.5 `Requests.mch`

| Item | Conteúdo |
|------|----------|
| Variáveis | `r_requests`, `r_trip`, `r_passenger`, `r_seats`, `r_status` |
| Criação | `create_request` |
| Status unitário | `set_accepted`, `set_refused`, `set_cancelled` |
| Em lote | `refuse_pending_of_trip`, `cancel_active_of_trip` |
| Queries | status, seats, trip, passenger, exists, `has_active_on`, `r_is_accepted_on`, `min_fitting_pending` |

**Importante:** o módulo Requests, sozinho, **não** valida “usuário verificado” nem “viagem open”. Ele é um repositório de pedidos. A **fachada** (`Blablacar_i`) junta as regras cruzadas.

### 10.6 `History.mch`

| Item | Conteúdo |
|------|----------|
| Variáveis | `h_history_len`, `h_hist` |
| Mutação | `append(tt)` — só se não estiver no hist e houver espaço |
| Queries | `h_history_length`, `h_history_at`, `h_history_position` |

`h_hist : 1..h_history_len >-> TRIPS` — mesma ideia do `hist` da fachada.

---

## 11. Camada 4 — orquestração `Blablacar_i`

Arquivo: `Blablacar_i.imp`  
`REFINES BlablacarR`  
`SEES Blablacar_ctx`  
`IMPORTS Users, Trips, Requests, History`

### 11.1 Sem estado próprio — só gluing

```text
users = u_users & verified = u_verified & score = u_score &
trips = t_trips & driver = t_driver & … &
requests = r_requests & … &
history_len = h_history_len & hist = h_hist
```

Leitura: “o estado que a fachada prometia **é exatamente** o estado das peças importadas”.

### 11.2 Mutações: da guarda monolítica à sequência

**Abstrato / R** — um `IF` grande olhando várias variáveis de uma vez.

**`_i`** — não lê as variáveis importadas “soltas” na guarda; **chama queries** e depois a mutação.

Exemplo mental de `request_ride` no `_i`:

```text
user_present ← u_user_exists(uu)
trip_present ← t_trip_exists(tt)
req_present  ← r_request_exists(rq)
… verified_ok, score_val, trip_stat, driver_id, trip_seats, trip_occ, has_active …
IF tudo ok THEN rr ← create_request(...) ELSE rr := failed
```

**Por quê:** operação importada só pode ser chamada dentro da pré-condição dela. Consultar antes evita PO “chamada ilegal”.

### 11.3 Exemplos de orquestração

#### `create_trip` no `_i`

1. `u_user_exists(dd)`
2. se existe: `u_is_verified(dd)`
3. se verificado e `oo /= dest`: `t_create_trip(...)`
4. senão: `failed`

(A verificação do motorista **não** está dentro de `Trips` — está na fachada.)

#### `accept_request` no `_i`

1. pedido existe e está `pending`?
2. quem age é o motorista? viagem `open`? cabe?
3. `add_occupation(tt, rseats)`
4. se ok → `set_accepted(rq)`
5. se a viagem ficou `full` → `refuse_pending_of_trip(tt)`

#### `finish_trip` no `_i`

1. motorista + status `ongoing`?
2. `set_finished(tt)`
3. se ok → `append(tt)` no History

#### `auto_accept_fitting` no `_i`

Substitui `min` por um `WHILE` que varre ids `1..100` e pega o **primeiro** elegível (isso *é* o mínimo):

```text
ii := req0; fit_found := FALSE; chosen_req := req0
WHILE ii ≤ 100 ∧ fit_found = FALSE DO
  se request ii existe, pending, viagem open e cabe
    então chosen_req := ii; fit_found := TRUE
  ii := ii + 1
END
IF fit_found THEN add_occupation + set_accepted (+ refuse se full)
ELSE failed
```

O `WHILE` tem `INVARIANT` e `VARIANT` para o Atelier-B provar terminação e corretude parcial.

```mermaid
flowchart TB
  S[Começa ii=req0] --> Q{request ii existe e elegível?}
  Q -->|sim| F[chosen_req:=ii fit_found:=TRUE]
  Q -->|não| I[ii := ii+1]
  F --> I2[ii := ii+1]
  I --> C{ii≤100 e not fit_found?}
  I2 --> C
  C -->|sim| Q
  C -->|não| D{fit_found?}
  D -->|sim| A[aceitar chosen_req via ops dos módulos]
  D -->|não| X[rr := failed]
```

---

## 12. Camada 5 — implementações concretas `*_i`

**Papel:** trocar conjuntos/funções por arrays totalizados no carrier finito (`VALUES`).

### 12.1 Padrão Users (Trips/Requests são análogos)

| Abstrato (`Users.mch`) | Concreto (`Users_i.imp`) | Ligação |
|------------------------|--------------------------|---------|
| `u_users <: USERS` | `u_flag : USERS --> BOOL` | `u_users = u_flag~[{TRUE}]` |
| `u_verified : u_users --> BOOL` | `u_verified_arr : USERS --> BOOL` | `u_verified = (u_users <| u_verified_arr)` |
| `u_score : u_users --> 0..5` | `u_score_arr : USERS --> 0..5` | idem |
| `uu : u_users` | `u_flag(uu) = TRUE` | |
| `u_users := u_users \/ {uu}` | `u_flag(uu) := TRUE` | |
| Init `{}` | `WHILE` com `ii := user0` zera arrays no carrier | usa `user0` (tipado), não literal `1` cru |

```mermaid
flowchart LR
  subgraph abs ["Abstrato"]
    S["u_users <: USERS"]
  end
  subgraph conc ["Concreto"]
    F["u_flag: USERS → BOOL"]
  end
  S -->|"u_users = u_flag~ TRUE"| F
```

**Exemplo `u_register` concreto:**

- se `u_flag(uu) = FALSE` → `u_flag(uu) := TRUE`, verified=FALSE, score=0, `rr := ok`
- senão → `failed`

### 12.2 Trips_i — arrays e loops de init

Arrays: `t_flag`, `t_driver_arr`, `t_origin_arr`, `t_destination_arr`, `t_seats_arr`, `t_price_arr`, `t_status_arr`, `t_occupation_arr`.

Init: `WHILE ii <= 50` a partir de `trip0`; defaults tipados (`t_driver_arr(ii) := user0`, `t_origin_arr(ii) := loc0`, …).

`add_occupation` concreto: incrementa array; se `occupation == seats` → status `full`.

### 12.3 Requests_i — loops que realizam operações em lote

`refuse_pending_of_trip(tt)` e `cancel_active_of_trip(tt)` viram `WHILE ii = 1..100` varrendo o array e alterando status quando a viagem bate.

`has_active_on` / `r_is_accepted_on` também são buscas lineares com `fit_found`.

### 12.4 History_i — sequência → vetor prefixado

| Abstrato | Concreto |
|----------|----------|
| `h_hist : 1..h_history_len >-> TRIPS` | `h_arr : 1..max_hist --> TRIPS` + `h_history_len` |
| Ligação | `h_hist = (1..h_history_len) <| h_arr` |
| `hist~(tt)` | `WHILE` até achar `tt` no prefixo usado |
| `append` | escreve em `h_arr(len+1)` e incrementa len (após checar duplicata) |

### 12.5 O que a IMPLEMENTATION pode / não pode (lembrete)

**Pode:** `:=`, `;`, `IF`, `WHILE` (com invariante/variante), `VAR`, chamadas a ops importadas, arrays (`CONCRETE_VARIABLES`).

**Não pode (na prática para Translate):** `ANY` livre, conjuntos “infinitos”, operações matemáticas não traduzíveis sem política.

---

## 13. Camada 6 — código C, stub, bridge e UI

### 13.1 Pipeline de execução

```mermaid
flowchart LR
  UI[HTML / product.js] -->|POST /op JSON| BR[bridge/server.py]
  BR -->|linha JSON stdin| CLI[blablacar_cli --cli]
  CLI --> F[Blablacar__* em C]
  F --> ST[stub OU C do Translate]
```

### 13.2 Regras da interface

- **C do sistema:** gerado automaticamente pelo Atelier-B (`Translate`). Não editar o corpo gerado.
- **Manual:** só `Main.c` e a UI/ponte.
- `Main` inclui **apenas** a fachada (`Blablacar.h`). Não chamar `Users.h` / `Trips.h` / … — isso burlaria o `Blablacar_i`.
- Interface **burra:** sem `if` de regra de negócio; a defensiva está nas ops B.

### 13.3 `Main.c` — o que faz

Modos:

- `--demo`: sequência fixa (register → verify → create_trip → request → accept → start → finish → history).
- `--cli`: lê linhas JSON `{"op":"register","args":[1]}` e responde `{"report":"ok"}` ou `{"report":"failed"}` (queries também podem trazer `"out"`).

O `dispatch` é um grande `if/else` por nome de operação: chama `Blablacar__…` e emite JSON. **Não** valida origem≠destino etc. — só checa aridade mínima (`NEED(k)`).

### 13.4 Stub vs Translate

| | Stub (`c/generated/stub/`) | Translate (Atelier-B) |
|--|---------------------------|------------------------|
| Origem | Escrito à mão para desenvolver UI/CLI | Gerado das `_i` |
| Fidelidade | Espelha as regras da fachada (para demo) | É o artefato “oficial” da cadeia B |
| Uso | Default do `build.ps1` se não houver C gerado | Copiar `.c`/`.h` para `generated/` e recompilar |

O stub guarda arrays C (`u_exists[]`, `t_status[]`, …) e implementa as mesmas guardas. **Não substitui** a prova formal; só permite exercitar a fachada antes do Translate.

Headers espelham enums do contexto:

```text
TRIP_STATUS: open=0, full=1, ongoing=2, finished=3, cancelled=4
REQ_STATUS:  pending=0, accepted=1, refused=2, cancelled_req=3
REPORT:      ok=0, failed=1
max_seats=8, min_score=0, max_hist=50
```

### 13.5 Bridge (`server.py`)

- Serve `index.html`, `product.js`, `styles.css`.
- Mantém **um** processo `blablacar_cli --cli` vivo (estado persistente).
- `POST /op` → escreve JSON no stdin → lê uma linha de stdout → devolve JSON.
- `POST /reset` → chama `reset` / `INITIALISATION` na máquina.

### 13.6 UI (`product.js`) — como lista entidades sem `list_*`

O B **não** devolve conjuntos pela fachada. Em vez disso exporta:

- `user_exists(uu)`, `trip_exists(tt)`, `request_exists(rq)` → BOOL

A UI varre ids no carrier (ex.: `1..32`), pergunta `*_exists` e monta cards só para quem a máquina diz que existe. Depois usa queries (`get_driver`, `get_trip_status`, …).

Isso **não** é validação de negócio: é **descoberta de estado**. Botões de ação ficam visíveis; se a chamada for inválida, a máquina devolve `failed` e a UI mostra toast.

---

## 14. Dois fios condutores atravessando todas as camadas

### 14.1 `auto_accept_fitting`

```mermaid
flowchart TB
  A["Blablacar.mch<br/>ANY: aceite ALGUM elegível"]
  B["BlablacarR.ref<br/>min: aceite o MENOR id"]
  C["Blablacar_i.imp<br/>WHILE 1..100: primeiro elegível<br/>+ add_occupation / set_accepted"]
  D["Requests_i / Trips_i<br/>arrays concretos"]

  A --> B --> C --> D
```

Efeito observável permitido: sempre um dos que a abstrata já permitia.

### 14.2 `history_position`

```mermaid
flowchart TB
  A["Blablacar.mch<br/>PRE + ANY ii com hist(ii)=tt"]
  B["BlablacarR.ref<br/>BEGIN + nn := hist~(tt)"]
  C["Blablacar_i.imp<br/>delega h_history_position"]
  D["History_i.imp<br/>WHILE no array até achar tt"]

  A --> B --> C --> D
```

Mesmo valor, forma cada vez mais calculável / traduzível.

### 14.3 Cenário feliz completo (visão sistema)

```mermaid
sequenceDiagram
  participant U as Usuário/UI
  participant F as Fachada Blablacar
  participant Us as Users
  participant T as Trips
  participant R as Requests
  participant H as History

  U->>F: register(1), register(2)
  F->>Us: u_register
  U->>F: verify_user(1), verify_user(2)
  F->>Us: u_verify_user
  U->>F: create_trip(1, motorista=1, …)
  F->>Us: u_user_exists / u_is_verified
  F->>T: t_create_trip
  U->>F: request_ride(1, viagem=1, pass=2, …)
  F->>Us: checks
  F->>T: checks
  F->>R: create_request
  U->>F: accept_request(1, motorista=1)
  F->>T: add_occupation
  F->>R: set_accepted (+ refuse_pending se full)
  U->>F: start_trip(1,1)
  F->>R: refuse_pending_of_trip
  F->>T: set_ongoing
  U->>F: finish_trip(1,1)
  F->>T: set_finished
  F->>H: append(1)
```

---

## 15. Interface burra e programação defensiva

### 15.1 O que significa “interface burra”

A UI / `Main.c` / bridge:

- **Não** implementa lógica de verificação de pré-condições de negócio.
- **Apenas** chama as operações da fachada e mostra o resultado (`ok` / `failed` ou valor de query).
- Espelho de sessão (ids conhecidos), labels e toasts são OK.
- **Não** esconder/mostrar botões conforme “só se for motorista”. Mostre as ações; a máquina devolve `failed` quando inválido.

### 15.2 Duas abordagens de sala (e a escolhida)

1. **Programação defensiva (v2):** mutações totais com `REPORT = {ok, failed}` — a UI chama sempre e lê o status. **← escolhida nesta entrega.**
2. **Ops `can_*`:** checagens explícitas na máquina, depois a mutação — a UI ainda só dispara chamadas, sem reimplementar a guarda.

### 15.3 Mutações vs queries

| | Mutações | Queries |
|--|----------|---------|
| Retorno | `ok`/`failed` | valor (`BOOL`, NAT, status, id) |
| Chamada inválida | `failed` | na abstrata: ilegal via `PRE`; no concreto/UI: UI evita com `*_exists` ou assume uso correto |
| Exemplos | `register`, `accept_request` | `remaining_seats`, `get_driver` |

---

## 16. Como validar (ProB, Atelier-B, C, UI)

```mermaid
flowchart TB
  P[ProB: animar Blablacar.mch] --> A[Atelier-B: type-check + POs]
  A --> T[Translate → .c/.h]
  T --> M[Main.c + build.ps1]
  M --> U[UI via bridge]
```

### 16.1 ProB — cenário feliz sugerido

| # | Operação | Esperado |
|---|----------|----------|
| 1 | `register(1)` | `ok` |
| 2 | `register(2)` | `ok` |
| 3 | `verify_user(1)` | `ok` |
| 4 | `verify_user(2)` | `ok` |
| 5 | `create_trip(1, 1, 1, 2, 2, 10)` | `ok` |
| 6 | `remaining_seats(1)` | `2` |
| 7 | `request_ride(1, 1, 2, 2)` | `ok` |
| 8 | `accept_request(1, 1)` | `ok` (tende a `full`) |
| 9 | `start_trip(1, 1)` | `ok` |
| 10 | `finish_trip(1, 1)` | `ok` |
| 11 | `history_length` | ≥ 1 |

### 16.2 Cenários `failed` úteis

| Operação | Por quê falha |
|----------|---------------|
| `register(1)` de novo | já cadastrado |
| `request_ride` com não verificado | guarda |
| `create_trip` com origem = destino | guarda |
| `accept_request` com `uu ≠ driver` | só motorista |
| `cancel_request` com `uu ≠ passenger` | só quem pediu |
| `start_trip` com occupation 0 | precisa ≥ 1 |
| `finish_trip` sem `ongoing` | status |

### 16.3 Build e UI (Windows)

```powershell
cd refinamento-implementacao-v2\c
powershell -ExecutionPolicy Bypass -File .\build.ps1
.\blablacar_cli.exe --demo

py -3 .\bridge\server.py
# abrir http://127.0.0.1:8765/
```

---

## 17. Decisões de desenho da v2

| Decisão | Escolha | Motivo |
|---------|---------|--------|
| Topo | `Blablacar → BlablacarR → Blablacar_i` | Passo R remove `ANY` |
| Componentes | `M → _i` sem `*R` | Menos cadeias de prova que a v1 |
| History | Módulo separado | Facilita `append` / `history_position` e a apresentação |
| Mutações | Defensivas `ok`/`failed` | UI burra + PRE não vai para C |
| Dados concretos | Flags + arrays no carrier | Padrão traduzível Atelier-B |
| Política auto_accept | `min` / primeiro id no loop | Determinismo ⊆ ANY abstrato |
| Trabalho | Pasta isolada `refinamento-implementacao-v2/` | Não misturar com a raiz (entrega 1) |

**Consequência:** distância abstrato→`_i` maior nos componentes. Se POs pesarem demais, dá para reintroduzir `*R` pontualmente (como na v1).

---

## 18. Tabela-resumo final e ordem de leitura

### 18.1 De X (abstrato) para Y (concreto)

| Tema | Abstrato (X) | Refinamento / implementação (Y) | Motivo |
|------|--------------|----------------------------------|--------|
| Papel da fachada | Tudo em uma máquina | Spec → R → `_i` orquestra | Separar o quê / escolha / onde mora o dado |
| Estado | Um bloco de variáveis | Users / Trips / Requests / History | Módulos menores |
| Invariante no `.ref` | Tipagem + regras | Só tipagem (no texto) | R foca algoritmo |
| `auto_accept` | `ANY rq` | `min` → `WHILE` do menor id | Uma execução ⊆ spec |
| `history_position` | `ANY ii` | `hist~` → `WHILE` no array | Mesmo valor, forma calculável |
| Queries | `PRE … THEN` | `BEGIN …` (+ checks na `_i`) | PRE não vira C |
| Conjuntos / funções | `<:`, `-->`, `<+` | flags / arrays | Representação gerável |
| Ligação | — | `users = u_users`, `u_users = u_flag~[{TRUE}]`, … | Concreto *significa* abstrato |
| `*R` nos componentes | (v1 tinha) | Ausentes na v2 | Menos artefatos |

### 18.2 O que *não* muda de propósito

- Nomes e parâmetros das operações da fachada.
- Significado observável: o concreto só realiza um **subconjunto** dos efeitos que a abstrata permitia.
- Retorno defensivo `ok` / `failed` nas mutações.
- Corpo das mutações “normais” entre `.mch` e `.ref` (o salto grande delas é no `_i`, por causa dos `IMPORTS`).

Se algo no concreto fosse impossível na abstrata, o refinamento estaria errado — as obrigações de prova do Atelier-B existem para barrar isso.

### 18.3 Ordem sugerida para estudar os arquivos

1. `Blablacar_ctx.mch` — vocabulário  
2. `Blablacar.mch` — regras + `ANY` / `PRE`  
3. `BlablacarR.ref` — só determinismo / queries (diff pequeno)  
4. `Users.mch` → `Users_i.imp` — gluing conjunto→array  
5. `Trips` / `Requests` / `History` (+ `_i`) — mesmo padrão  
6. `Blablacar_i.imp` — orquestração + `WHILE` do `auto_accept`  
7. `c/Main.c` + `c/ui/product.js` — uso externo burro  

### 18.4 Checklist mental “estou entendendo?”

- [ ] Sei o que é MACHINE / REFINEMENT / IMPLEMENTATION.
- [ ] Sei o que é invariante e gluing.
- [ ] Sei por que `REPORT` existe e por que a UI é burra.
- [ ] Sei a diferença entre `PRE` e `IF … failed`.
- [ ] Sei por que `ANY` vira `min` e depois `WHILE`.
- [ ] Sei por que `users` e `u_users` têm nomes diferentes.
- [ ] Sei que `Blablacar_i` não guarda estado — só importa e orquestra.
- [ ] Sei que conjuntos viram flags/arrays com ligação explícita.
- [ ] Sei que a UI descobre entidades com `*_exists`, não com `list_*`.

---

*Fim da documentação completa da pasta `refinamento-implementacao-v2/`.*
