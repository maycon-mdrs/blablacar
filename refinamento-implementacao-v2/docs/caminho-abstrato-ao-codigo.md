# Do abstrato ao código: caminho completo da v2

Este documento explica, passo a passo, como saímos da máquina abstrata `Blablacar` até o programa em C, passando por **refinamento** e **implementação**. A ideia é que você consiga ler cada arquivo da pasta `refinamento-implementacao-v2/` sabendo **o que permanece**, **o que muda** e **por quê**.

Base teórica: aulas 09 (não-determinismo), 10 (estruturação), 11 (refinamento de dados), 12 (refinamento de não-determinismo) e 15 (implementação) da disciplina DIM0516.

---

## 1. O que o método B está tentando fazer

No método B, não escrevemos o programa de uma vez. Construímos uma **cadeia** de artefatos, cada um mais próximo do computador que o anterior:

```text
MACHINE (o quê)
    ? REFINEMENT (decisões de projeto)
        ? IMPLEMENTATION (como, em AMN traduzível)
            ? código C (executável)
```

Cada seta exige **obrigações de prova**: o nível de baixo deve se comportar, do ponto de vista do usuário, como o nível de cima. O usuário só vê a **interface** (nomes das operações, entradas e saídas). Ele **não** pode “sentir” que a representação interna mudou.

### Vocabulário mínimo

| Termo | Significado simples |
|-------|---------------------|
| **MACHINE** | Especificação: diz *o que* o sistema faz, com matemática (conjuntos, funções, relações). |
| **REFINEMENT** | Passo intermediário: toma decisões (menos `ANY`, outra estrutura de dados), mas ainda pode ser abstrato. |
| **IMPLEMENTATION** | Último refinamento: só usa construtores traduzíveis para código (`:=`, `;`, `IF`, `WHILE`, `VAR`, chamadas de operações). |
| **Invariante** | Propriedades que sempre devem valer sobre o estado. |
| **Invariante de ligação** | Predicado que diz como o estado concreto “representa” o estado abstrato (ex.: `users = u_set`). |
| **Não-determinismo** | A especificação deixa várias escolhas válidas (`ANY`, `CHOICE`, …). No refinamento, escolhemos *uma* política. |
| **Programação defensiva** | Em vez de `PRE` que “explode” se chamada fora da condição, a operação devolve `ok`/`failed`. |
| **SEES** | “Enxergar” conjuntos/constantes de outra máquina (aqui: `Blablacar_ctx`). |
| **IMPORTS** | Na implementação: trazer máquinas menores e usá-las só via operações (encapsulamento). |
| **CONCRETE_VARIABLES** | Variáveis concretas (arrays, inteiros) permitidas em implementações no Atelier-B. |
| **VALUES** | Na `_i` do contexto: concretiza carriers e testemunhos (`USERS = 1..20`, `user0 = 1`, …) para o tradutor B→C. |

### Por que não pular direto para `IMPLEMENTATION`?

A distância semântica entre a `MACHINE` e o código pode ser grande demais; as obrigações de prova ficam difíceis. Um `REFINEMENT` no meio **quebra** essa distância em passos menores (aula 11).

---

## 2. Mapa da v2 (o que existe e para que serve)

```mermaid
flowchart TB
  CTX[Blablacar_ctx]
  CTXi[Blablacar_ctx_i]
  BC[Blablacar]
  BCR[BlablacarR]
  BCi[Blablacar_i]
  U[Users]
  T[Trips]
  R[Requests]
  H[History]
  Ui[Users_i]
  Ti[Trips_i]
  Ri[Requests_i]
  Hi[History_i]
  C[c/Main.c]

  CTX --- CTXi
  BC --> BCR --> BCi
  BCi -->|IMPORTS| U
  BCi -->|IMPORTS| T
  BCi -->|IMPORTS| R
  BCi -->|IMPORTS| H
  U --> Ui
  T --> Ti
  R --> Ri
  H --> Hi
  BCi -.->|tradução Atelier-B| C
  CTX -.-> BC
  CTX -.-> BCR
  CTX -.-> BCi
  CTX -.-> U
  CTX -.-> T
  CTX -.-> R
  CTX -.-> H
```

Há **duas histórias em paralelo**:

1. **Fachada** (sistema completo): `Blablacar ? BlablacarR ? Blablacar_i`
2. **Componentes** (partes do estado): cada um `M ? _i` (sem `*R` intermediário nesta v2)

A fachada abstrata ainda concentra *tudo*. Só na implementação `Blablacar_i` o estado é **partido** em Users / Trips / Requests / History. Isso é uma decisão de projeto da v2 (ver `docs/decisoes/02-refinamento-estruturado.md`).

---

## 3. Camada 0 — contexto (`Blablacar_ctx`)

Antes da máquina de negócio, existe o **contexto**: conjuntos e constantes compartilhados.

```text
SETS: TRIP_STATUS, REQ_STATUS, REPORT (enumerados)
CONSTANTS:
  USERS = 1..20, TRIPS = 1..50, LOCATIONS = 1..30, REQUESTS = 1..100
  min_score, max_seats, max_hist
  user0, trip0, loc0, req0   (= 1, tipados no carrier)
```

- **Carriers inteiros** (não deferidos): para o Atelier-B aceitar `min` / aritmética / loops já na abstrata e no `.ref`.
- **Enumerados**: valores nomeados (`open`, `full`, `ok`, `failed`, …).
- **`REPORT = {ok, failed}`**: base da programação defensiva na fachada.
- **`user0` / `trip0` / `loc0` / `req0`**: testemunhos tipados (padrão `ee0` do RobustFifo).

**Por que existem?** O literal `1` é `INTEGER`. Arrays `USERS --> …` / `TRIPS --> …` (e o índice do `WHILE` quando o domínio é o carrier) exigem valor **do tipo do carrier**. Sem `user0 : USERS & user0 = 1` (e análogos), o type-check rejeita `arr(ii) := 1` e `ii := 1` com *incompatible types* / *INTEGER vs USERS|TRIPS*. Não são entidades de negócio — só dummies tipados para init e loops.

A implementação do contexto, `Blablacar_ctx_i`, **repete** tudo em `VALUES` (o Atelier-B exige, mesmo com igualdades no `PROPERTIES`):

```text
VALUES
  USERS = 1..20;  TRIPS = 1..50;  LOCATIONS = 1..30;  REQUESTS = 1..100;
  min_score = 0;  max_seats = 8;  max_hist = 50;
  user0 = 1;  trip0 = 1;  loc0 = 1;  req0 = 1
```

---

## 4. Camada 1 — máquina abstrata `Blablacar`

### Papel

É o **contrato** do sistema BlaBlaCar: estado + invariante + operações. Fala em matemática (conjuntos, funções totais sobre o domínio atual, relações, quantificadores).

### Estado (o que ela modela)

| Variáveis | Significado |
|-----------|-------------|
| `users`, `verified`, `score` | Cadastro e perfil |
| `trips`, `driver`, `origin`, `destination`, `seats`, `price`, `trip_status`, `occupation` | Viagens |
| `requests`, `req_trip`, `req_passenger`, `req_seats`, `req_status` | Pedidos de carona |
| `history_len`, `hist` | Histórico de viagens finalizadas (`hist` é injeção `1..history_len >-> trips`) |

### Invariante (regras de negócio)

Além dos tipos (`verified : users --> BOOL`, etc.), há regras cruzadas, por exemplo:

- origem ? destino;
- passageiro ? motorista;
- ocupação ? assentos; `open` ? ainda há vaga; `full` ? ocupação = assentos;
- no máximo um pedido `pending`/`accepted` por (passageiro, viagem);
- se a viagem está `ongoing`/`finished`/`cancelled`, não há pedido `pending`;
- tudo no histórico está `finished`.

Essas regras **não desaparecem** nas camadas seguintes: ou continuam escritas, ou passam a ser garantidas pela composição dos componentes + invariante de ligação.

### Estilo das operações

Mutações usam `PRE` (só tipagem do parâmetro) + `IF ... THEN rr := ok || ... ELSE rr := failed` (padrão RobustFifo / Atelier-B). Consultas usam `PRE` de contrato (ex.: `remaining_seats`, `history_at`).

Dois pontos **ainda abstratos demais** para virar código direto:

1. **`auto_accept_fitting`** usa `ANY rq WHERE ...` — “escolha *algum* pedido que caiba”. Vários pedidos podem satisfazer a guarda; a especificação não diz *qual*.
2. **`history_position`** usa `ANY ii WHERE hist(ii) = tt` — embora a injeção garanta unicidade, a escrita ainda é não-determinística na sintaxe.

Isso é intencional (aula 09): na especificação, adia-se a política de escolha.

---

## 5. Passo `Blablacar` ? `BlablacarR`

### O que é um `REFINEMENT`

```text
REFINEMENT BlablacarR
REFINES Blablacar
```

`BlablacarR` **refina** `Blablacar`: mesma interface (mesmas operações, mesmos parâmetros e resultados), mas com decisões de projeto. O usuário externo não deve perceber diferença de comportamento *permitido*; o que muda é *como* chegamos lá (e eliminamos escolhas extras).

### O que **manteve** (quase tudo)

| Aspecto | Situação em `BlablacarR` |
|---------|---------------------------|
| Lista de variáveis | **Igual** (`users`, `trips`, …, `hist`) |
| Inicialização | **Igual** (tudo vazio / `history_len = 0`) |
| Assinatura das operações | **Igual** |
| Corpo da maioria das mutações | **Igual** (`register`, `create_trip`, `accept_request`, `finish_trip`, …) |
| `SEES Blablacar_ctx` | **Igual** |

Ou seja: neste passo **não** houve refinamento de dados (não trocamos conjunto por array). Foi sobretudo **refinamento de não-determinismo** + limpeza de forma.

### O que **mudou** e por quê

#### 5.1 Invariante enxuto

Em `Blablacar`, o invariante tem tipos **e** regras de negócio longas.

Em `BlablacarR`, o invariante escrito fica só nos **tipos** das variáveis:

```text
users <: USERS & verified : users --> BOOL & ... & hist : 1..history_len >-> trips
```

**Por quê?** No refinamento, as obrigações já exigem que o comportamento concreto “case” com o abstrato sob o invariante de ligação. Aqui as variáveis são as mesmas (ligação implícita: identidade). As regras de negócio continuam valendo porque as operações que as preservavam foram mantidas (ou tornadas mais determinísticas sem sair do comportamento abstrato). Em outras palavras: o passo R não redesenha o estado; só remove não-determinismo.

#### 5.2 `auto_accept_fitting`: de `ANY` para `min`

**Antes (`Blablacar`):**

```text
ANY rq WHERE
  rq : requests & req_status(rq) = pending & ...
THEN
  ... aceita esse rq ...
END
```

Significado: “pegue **qualquer** pedido pendente que caiba”. Se há vários, qualquer um é válido na especificação.

**Depois (`BlablacarR`):**

```text
rq = min({ r | r : requests & ... cabe ... })
```

Significado: “entre os que cabem, escolha o de **menor identificador**”.

Isso é o padrão da aula 12 (`e :: S` refinado para `e := min(S)`). Continuamos dentro do que a abstração permitia (o `min` é *um* dos valores que o `ANY` poderia ter escolhido), mas agora a operação é **determinística** — essencial para implementar depois com um loop que varre IDs em ordem.

#### 5.3 `history_position`: de `ANY` para inversa

**Antes:** `ANY ii WHERE hist(ii) = tt THEN nn := ii`

**Depois:** `nn := hist~(tt)`

Como `hist` é injeção, a inversa sobre a imagem é função: existe no máximo um `ii`. A forma com `~` é determinística e direta.

#### 5.4 Consultas: `PRE` some do texto do refinamento

Nas consultas (`remaining_seats`, `is_verified`, …), `BlablacarR` escreve `BEGIN ... END` sem repetir o `PRE`.

**Por quê?** A pré-condição da operação abstrata **continua valendo** no refinamento: fica **implícita**. Quem chama fora do `PRE` já estava fora do contrato. O corpo do refinamento pode assumir que a pré-condição vale (aula 11, exemplo Team).

### Resumo visual deste passo

```text
Blablacar                          BlablacarR
?????????                          ??????????
estado matemático          =       mesmo estado
regras de negócio          =       preservadas pelo comportamento
ANY em auto_accept         ?       min(...)  (política fixa)
ANY em history_position    ?       hist~(tt)
PRE nas consultas          ?       implícito
```

---

## 6. Passo `BlablacarR` ? `Blablacar_i` (implementação da fachada)

### O que é `IMPLEMENTATION`

```text
IMPLEMENTATION Blablacar_i
REFINES BlablacarR
IMPORTS Users, Trips, Requests, History
```

É o **último** refinamento da fachada: deve ser traduzível para C. Restrições importantes (aula 15):

- sem `ANY` / não-determinismo residual;
- composição sequencial `;` (não só `||`);
- `IF`, `VAR`, `WHILE` com invariante e variante;
- estado da fachada **não** fica em `VARIABLES` próprias: vem das máquinas **importadas**;
- acesso ao estado importado **somente** via operações (encapsulamento).

### Invariante de ligação (o coração deste passo)

```text
users = u_set &
verified = u_verified &
score = u_score &
trips = t_set &
...
history_len = h_len &
hist = h_seq
```

Leitura: “o que a fachada chamava de `users` **é** o `u_set` de Users; o que chamava de `hist` **é** o `h_seq` de History; …”

Isso é o **invariante de ligação**: conecta o estado que `BlablacarR` ainda via monolítico às variáveis dos quatro componentes. Sem ele, não há prova de que orquestrar Users+Trips+Requests+History implementa a fachada.

### O que **manteve**

| Aspecto | Situação |
|---------|----------|
| Nomes e assinaturas das operações | Iguais à fachada |
| Significado observável (`ok`/`failed`, consultas) | Deve coincidir com `BlablacarR` |
| Contexto `SEES Blablacar_ctx` | Mantido |

### O que **mudou**

#### 6.1 De atribuições paralelas para orquestração

Em `Blablacar`/`BlablacarR`, `create_trip` atualiza várias funções de uma vez com `||`.

Em `Blablacar_i`, a operação:

1. consulta Users (`user_exists`, `u_is_verified`);
2. se as regras cruzadas passam, chama `t_create_trip` em Trips;
3. senão devolve `failed`.

A fachada virou um **maestro**: regras que cruzam componentes ficam nela; cada componente cuida do seu pedaço.

Exemplo mental — `request_ride` na `_i`:

1. pergunta se usuário/viagem/pedido existem;
2. lê verified, score, status, motorista, assentos, ocupação;
3. pergunta `has_active_on`;
4. só então chama `create_request`.

Isso implementa, em passos sequenciais, o grande `IF` monolítico da especificação.

#### 6.2 `auto_accept_fitting` vira loop

No R tínhamos `min` do conjunto. Na `_i` isso vira:

```text
ii := 1;
WHILE ii <= 100 & found = FALSE DO
  ... se request ii existe, está pending e cabe: found := TRUE; rq := ii ...
  ii := ii + 1
INVARIANT ...
VARIANT 101 - ii
END
```

Como `REQUESTS = 1..100` no `VALUES`, varrer `ii` do menor ao maior **realiza** a política `min`. O `WHILE` exige invariante e variante (aula 14/15): prova de correção parcial + terminação.

#### 6.3 Operações compostas viram várias chamadas

`accept_request` abstrato atualizava ocupação, status da viagem e recusava outros pendentes “de uma vez”.

Na `_i`:

1. `add_occupation` (Trips — pode marcar `full`);
2. `set_accepted` (Requests);
3. se ficou `full`, `refuse_pending_of_trip`.

A ordem importa; a prova garante que o estado final ligado ainda corresponde ao efeito abstrato.

### O que a fachada `_i` **não** faz

Ela **não** guarda arrays. Quem implementa a representação concreta são `Users_i`, `Trips_i`, `Requests_i`, `History_i`. A fachada só importa as máquinas abstratas dos componentes e confia na interface delas (aula 15: desenvolvimento em separado).

---

## 7. Componentes: `M ? _i` (refinamento de dados)

Aqui a história muda de “remover `ANY`” para “trocar matemática por estrutura de computador”.

### Ideia geral (aula 11)

- Abstrato: `u_set <: USERS` (um conjunto).
- Concreto: `u_flag : USERS --> BOOL` e ligação `u_set = u_flag~[{TRUE}]` (array de flags).

O usuário das operações `u_register`, etc. continua vendo o mesmo contrato; por baixo, há arrays indexados pelos IDs finitos do `VALUES`.

### 7.1 Users ? Users_i

| Abstrato (`Users`) | Concreto (`Users_i`) | Ligação |
|--------------------|----------------------|---------|
| `u_set` | `u_flag` | `u_set = u_flag~[{TRUE}]` |
| `u_verified` | `u_verified_arr` | `u_verified = (u_set <| u_verified_arr)` |
| `u_score` | `u_score_arr` | `u_score = (u_set <| u_score_arr)` |

- `\/` e `<+` viram atribuições `u_flag(uu) := TRUE`, etc.
- Inicialização abstrata `{}` vira loop que zera os arrays (`ii := user0; WHILE ii <= 20`, alinhado a `USERS = 1..20`).
- `||` some; entra `;` (sequência).

**O que manteve:** mesmas operações, mesma lógica de `ok`/`failed`.  
**O que mudou:** representação do estado + estilo imperativo.

### 7.2 Trips ? Trips_i e Requests ? Requests_i

Mesmo padrão de “conjunto + funções parciais” ? “flag + arrays totais”:

- `t_set` ? `t_flag`
- `r_set` ? `r_flag`
- atributos em `*_arr`

Operações como `refuse_pending_of_trip`, que no abstrato usam imagem inversa e produto cartesiano (`pendings * {refused}`), na `_i` viram **loops** que percorrem `1..100` e atualizam célula a célula.

### 7.3 History ? History_i

| Abstrato | Concreto | Ligação |
|----------|----------|---------|
| `h_len` | `h_len` (mesma variável concreta) | igualdade |
| `h_seq : 1..h_len >-> TRIPS` | `h_arr : 1..max_hist --> TRIPS` | `h_seq = (1..h_len) <| h_arr` |

- `append` abstrato: um `<+` se `tt /: ran(h_seq)`.
- `append` concreto: loop procura se `tt` já aparece; se não, grava em `h_arr(h_len+1)` e incrementa `h_len`.
- `h_history_position`: em vez de `h_seq~(tt)`, um loop procura o índice.

Isso ilustra bem “refinamento de dados”: a matemática da injeção vira array + comprimento útil (`hwm` / `h_len`), exatamente no espírito dos exercícios MySet / arrays do curso.

### Por que a v2 **não** tem `UsersR`, `TripsR`, …?

Decisão consciente: menos elos de prova. O preço é um salto maior de `Users` (conjuntos) direto para `Users_i` (arrays). Se as POs ficarem pesadas, a documentação da decisão diz para reintroduzir `*R` pontualmente.

---

## 8. Como as regras cruzadas “sobrevivem” à partição

Na máquina única, uma regra como “passageiro verificado e score ? min_score para pedir carona” está no `IF` de `request_ride`.

Depois da partição:

- **Users** sabe verified/score, mas não sabe status da viagem;
- **Trips** sabe ocupação/status, mas não sabe score;
- **Requests** cria pedidos sem revalidar todas as regras de negócio da fachada;
- **Blablacar_i** reúne as consultas e só chama `create_request` se o conjunto de condições for verdadeiro.

Portanto: os componentes são **mais fracos** isoladamente (aceitam mais estados locais); a **fachada implementação** reconstrói as restrições globais na orquestração. O invariante de ligação + provas da `_i` garantem que isso ainda refina `BlablacarR`.

---

## 9. Do Atelier-B ao `Main.c`

1. Type-check / prova da árvore (ordem sugerida em `docs/atelier-b.md`):
   - contexto ? cada `M` e `_i` ? `Blablacar` ? `BlablacarR` ? `Blablacar_i`
2. Tradução das implementações para C (arquivos `.c`/`.h` gerados).
3. `c/Main.c` é uma **interface burra**: chama operações geradas e imprime `ok`/`failed`. Não contém a lógica de negócio — ela já foi especificada e refinada.

Carriers finitos do `VALUES` limitam a demo (no máximo 20 usuários, 50 viagens, 100 pedidos, histórico 50).

---

## 10. Tabela-mestre: o que muda em cada salto

| Transição | Tipo de passo | Mantém | Muda | Motivo |
|-----------|---------------|--------|------|--------|
| `ctx` ? `ctx_i` | Concretizar carriers/`user0` | Nomes das constantes | `VALUES` (= `PROPERTIES`) | Type-check + C |
| `Blablacar` ? `BlablacarR` | Refinamento de não-determinismo | Estado, quase todas as ops | `ANY`?`min`/`~`; PRE implícito; invariante tipado | Determinismo + POs menores |
| `BlablacarR` ? `Blablacar_i` | Implementação + estruturação | Interface da fachada | `IMPORTS`; ligação; `;` / `WHILE`; orquestração | Modularizar e traduzir |
| `Users` ? `Users_i` (e análogos) | Refinamento de dados | Interface do componente | Conjuntos/funções ? arrays + loops | Representação executável |
| `_i` ? C | Tradução | Semântica das ops concretas | Sintaxe C, `Main` | Executar no computador |

---

## 11. Como ler os arquivos na prática (roteiro de estudo)

1. Abra `Blablacar.mch` e entenda o invariante e **uma** operação mutável (`request_ride`) + **uma** com `ANY` (`auto_accept_fitting`).
2. Diff mental com `BlablacarR.ref`: procure só `auto_accept_fitting` e `history_position`.
3. Leia o invariante de `Blablacar_i.imp` (ligação) e depois **só** `register` e `create_trip` — veja o padrão “consultar componente / chamar componente”.
4. Em `Users.mch` vs `Users_i.imp`, foque no invariante de ligação `u_set = u_flag~[{TRUE}]`.
5. Em `History.mch` vs `History_i.imp`, compare `append` e `h_history_position` (matemática vs loop).
6. Só então volte a `auto_accept_fitting` na `_i` e conecte: `ANY` ? `min` ? `WHILE` em ordem crescente.

---

## 12. Frase de fechamento (para a apresentação)

> Começamos com uma máquina que diz **o que** o BlaBlaCar deve garantir, ainda com escolhas abertas (`ANY`). Em `BlablacarR` **fixamos a política** (`min`, inversa) sem mudar o estado. Em `Blablacar_i` **partimos o estado** em quatro máquinas e orquestramos as regras cruzadas. Cada componente, no seu `_i`, **troca conjuntos e funções por arrays** e loops. O contexto com `VALUES` torna tudo finito; o Atelier-B traduz; o `Main.c` só exerce a interface.

Se quiser aprofundar um salto só (por exemplo só `accept_request` do abstrato até as três chamadas na `_i`), use este documento como mapa e peça o “zoom” nessa operação.
