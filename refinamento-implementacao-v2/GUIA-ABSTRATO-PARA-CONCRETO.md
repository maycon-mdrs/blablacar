# Guia de bolso: do abstrato ao concreto (método B / Atelier-B)

Material de estudo para prova. Base: aulas 11–15 e capítulos de refinamento/implementação da DIM0516; exemplos da pasta `refinamento-implementacao-v2/`.

> **Nota de nomenclatura.** Na disciplina vocês usam o **método B clássico** (Atelier-B: `MACHINE` / `REFINEMENT` / `IMPLEMENTATION`). Muita gente chama de “Event-B” por hábito. O Event-B (Rodin) tem *events* e *gluing invariant*; no B clássico o equivalente é **operação** + **invariante de ligação**. As ideias abaixo valem nos dois; a sintaxe dos arquivos da v2 é B clássico.

---

## Sumário

1. [Mapa mental em 1 minuto](#1-mapa-mental-em-1-minuto)
2. [Camadas: o que muda em cada uma](#2-camadas-o-que-muda-em-cada-uma)
3. [Conjuntos](#3-conjuntos)
4. [Funções totais](#4-funções-totais)
5. [Funções parciais](#5-funções-parciais)
6. [Relações](#6-relações)
7. [Sequências](#7-sequências)
8. [ANY / não-determinismo](#8-any--não-determinismo)
9. [CHOICE e SELECT](#9-choice-e-select)
10. [Guards e PRE](#10-guards-e-pre)
11. [Invariantes (máquina vs laço)](#11-invariantes-máquina-vs-laço)
12. [Invariante de ligação (gluing)](#12-invariante-de-ligação-gluing)
13. [Refinamento de dados vs de comportamento](#13-refinamento-de-dados-vs-de-comportamento)
14. [O que a IMPLEMENTATION pode / não pode](#14-o-que-a-implementation-pode--não-pode)
15. [Como Atelier-B e ProB validam](#15-como-atelier-b-e-prob-validam)
16. [Tabela-resumo para cola mental](#16-tabela-resumo-para-cola-mental)
17. [Checklist pré-prova](#17-checklist-pré-prova)

---

## 1. Mapa mental em 1 minuto

| Abstrato (especificação) | Concreto (implementação) |
|--------------------------|---------------------------|
| Diz **o quê** | Diz **como** |
| Conjuntos, relações, `ANY` | Arrays, `IF`, `WHILE`, escolha fixa |
| Pode ser matemático | Tem de ser traduzível para C |
| Assinatura das ops | **A mesma** assinatura |

**Menor mudança possível:** troque a *representação* do dado, mantenha o *significado* via invariante de ligação. Não invente comportamento novo que a abstrata não permitia.

Na v2:

```mermaid
flowchart TB
  abs[Blablacar.mch<br/>abstrata: o quê + ANY]
  ref[BlablacarR.ref<br/>refinada: escolha fixa]
  imp[Blablacar_i.imp<br/>implementação: orquestra]
  abs --> ref --> imp
  imp --> U[Users]
  imp --> T[Trips]
  imp --> R[Requests]
  imp --> H[History]
  U --> Ui[Users_i]
  T --> Ti[Trips_i]
  R --> Ri[Requests_i]
  H --> Hi[History_i]
```

- **Topo (`BlablacarR`):** principalmente tira `ANY`.
- **Componentes (`*_i`):** principalmente trocam conjuntos/funções por arrays.

---

## 2. Camadas: o que muda em cada uma

| Arquivo | Papel |
|---------|--------|
| `Blablacar.mch` | MACHINE: regras + dados abstratos + pode ter `ANY` |
| `BlablacarR.ref` | REFINEMENT: mesma interface; escolha determinada |
| `Blablacar_i.imp` | IMPLEMENTATION: orquestra `IMPORTS`; ligação com estado das peças |
| `Users.mch` … | MACHINE das peças (estado fatiado) |
| `Users_i.imp` … | IMPLEMENTATION: arrays + loops; ligação com a peça abstrata |
| `Blablacar_ctx` / `_i` | Enumerados + carriers `1..N` + `user0`/… (testemunhos tipados: `1` sozinho é INTEGER); `VALUES` no `_i` |

**Pegadinha:** `IMPLEMENTATION` **já é** um refinamento (o último). Não precisa ter `.ref` se a distância for pequena — mas POs ficam mais pesadas.

---

## 3. Conjuntos

### O que é
Coleção sem ordem/duplicata: `u_users <: USERS`, `trips <: TRIPS`.

### Por que é abstrato
Em C não existe “conjunto matemático” nativo com união/pertinência barata e infinita. Precisa de estrutura finita.

### Conversão mínima (o padrão da v2)
Carrier finito + **array de flags** (BOOL):

- `x ∈ S`  →  `flag(x) = TRUE`
- `S ∪ {x}` → `flag(x) := TRUE`
- `S \ {x}` → `flag(x) := FALSE`
- `card(S)` → contar `TRUE` (loop) ou manter contador

```mermaid
flowchart LR
  subgraph abstrato ["Abstrato"]
    S["u_users <: USERS<br/>ex: duas pessoas cadastradas"]
  end
  subgraph concreto ["Concreto"]
    F["u_flag: USERS → BOOL<br/>TRUE só nos cadastrados"]
  end
  S -->|"ligação: u_users = u_flag~ TRUE"| F
```

### Exemplo v2 — Users

**Antes (`Users.mch`):**

```b
u_users <: USERS
…
u_users := u_users \/ {uu}
```

**Depois (`Users_i.imp`):**

```b
u_flag : USERS --> BOOL
…
u_flag(uu) := TRUE
```

**Ligação:**

```b
u_users = u_flag~[{TRUE}]
```

Mesmo padrão: `t_trips` / `t_flag` (Trips), `r_requests` / `r_flag` (Requests).

### Outras opções (prova)
- Lista/array denso + `hwm` (high-water mark), estilo Jobshop: `S = arr[0..hwm-1]`.
- Bitset se o carrier for pequeno.

### Pegadinha
Esquecer a ligação `S = flag~[{TRUE}]`. Sem ela, o Atelier-B não prova que `register` concreto refina o abstrato.

---

## 4. Funções totais

### O que é
`f : A --> B` — **todo** elemento de `A` tem exatamente uma imagem.

### Por que é abstrato
É matemática; em código vira tabela/`array[A]`.

### Conversão mínima
Array indexado por `A`, tipo `B`. Já é total se o domínio for o carrier inteiro.

### Exemplo v2
Depois que `USERS` é `1..20`, arrays como `u_flag : USERS --> BOOL` e `u_score_arr : USERS --> 0..5` são totais no carrier.

### Pegadinha
Na abstrata, `score : users --> 0..5` é total **só no subconjunto** `users` (ver seção seguinte). Não misture “total no carrier” com “total no domínio ativo”.

---

## 5. Funções parciais

### O que é
`f : A +-> B` ou, na prática da v2, `f : S --> B` com `S <: A` — só definida em parte de `A`.

### Por que é abstrato
“Definido só para alguns” não existe como tipo em C; o array costuma existir para todo índice.

### Conversão mínima (duas escolas)

**A) Array total + domínio à parte (v2)**  
Array no carrier inteiro + flag/conjunto dizendo quem “vale”:

```b
u_verified : u_users --> BOOL          /* parcial no carrier USERS */
u_verified_arr : USERS --> BOOL      /* total; lixo fora de u_users */
u_verified = (u_users <| u_verified_arr)
```

**B) Sentinela**  
Valor especial “undefined” (ex.: `0` se `0` não for id válido). Mais frágil; documente o sentinela no invariante.

### Exemplos v2

| Abstrato | Concreto | Ligação |
|----------|----------|---------|
| `u_verified : u_users --> BOOL` | `u_verified_arr` | `u_verified = (u_users <| u_verified_arr)` |
| `t_driver : t_trips --> USERS` | `t_driver_arr` | `t_driver = (t_trips <| t_driver_arr)` |
| `r_trip : r_requests --> TRIPS` | `r_trip_arr` | idem |

Valores fora do domínio ativo são **lixo controlado** (inicializados, mas a ligação ignora com `<|`).

### Pegadinha
Usar `f_arr(x)` na implementação sem garantir `flag(x) = TRUE` (domínio). A abstrata nem permitia aplicar `f(x)`.

---

## 6. Relações

### O que é
`r : A <-> B` — pares; um `a` pode ligar a vários `b` e vice-versa.

### Por que é abstrato
Não há “relação” em C; precisa de lista de pares, matriz booleana, ou dois arrays + regra.

### Conversão mínima
1. **Matriz** `A × B → BOOL` se ambos finitos e pequenos.
2. **Lista de pares** `(a,b)` + tamanho.
3. **Função para conjunto** (se for da forma `A → P(B)`), depois implementar o conjunto.

### Na v2
Quase tudo já foi modelado como **funções** (`r_trip`, `r_passenger`), não como relação livre. Isso **já é** um passo de “tornar implementável” na abstrata.

Relações aparecem em expressões (`req_trip~[{tt}]`, interseção com `pending`) — na `_i` viram **loops** que testam `r_trip_arr(ii) = tt & r_status_arr(ii) = pending`.

### Pegadinha
Provar refinamento de `r := r ∪ {a↦b}` quando o concreto usa matriz: o invariante tem de dizer `r = { (i,j) | M(i,j) = TRUE }`.

---

## 7. Sequências

### O que é
`s : seq(E)` ou, na v2, `h_hist : 1..h_history_len >-> TRIPS` — ordem importa; em geral injetora no histórico.

### Por que é abstrato
`seq` é tipo matemático; em C: array + comprimento.

### Conversão mínima

```text
h_hist          →  h_arr : 1..max_hist --> TRIPS
h_history_len   →  h_history_len (concreta com o mesmo nome; espelha history_len da fachada)
h_hist = (1..h_history_len) <| h_arr
```

Operações:

| Abstrato | Concreto |
|----------|----------|
| `h_hist <+ {(h_history_len+1) ↦ tt}` | `h_arr(h_history_len+1) := tt; h_history_len := h_history_len + 1` |
| `h_hist(i)` | `h_arr(i)` se `i ≤ h_history_len` |
| `h_hist~(tt)` | loop procurando `tt` |

### Exemplo v2 — History

**Antes:** `h_hist : 1..h_history_len >-> TRIPS`  
**Depois:** `h_arr` total em `1..max_hist` + ligação pelo prefixo `1..h_history_len`.

### Pegadinha
Atualizar `h_history_len` **antes** de escrever o slot (ou usar `h_history_len+1` com `||` na abstrata). Ordem errada quebra a ligação.

---

## 8. ANY / não-determinismo

### O que é
`ANY x WHERE P THEN S END` — “escolhe algum `x` que satisfaz `P`”. Também: `x :: T`, `CHOICE`, etc.

### Por que é abstrato
Especifica **permissão**, não algoritmo. Computador precisa de regra única.

### Conversão mínima (aula 12 — Allocate)

```text
ANY x WHERE x : S THEN … END
    →
x := min(S)   /* ou max(S), ou “primeiro no array” */
```

A execução concreta tem de ser **uma** das possíveis abstratas (não pode inventar estado fora do `ANY`).

### Exemplo v2 — Blablacar → BlablacarR

**Antes (`Blablacar.mch`):**

```b
ANY rq WHERE
  rq : requests & req_status(rq) = pending & …
THEN … END
```

**Depois (`BlablacarR.ref`):**

```b
rq = min({ r | r : requests & req_status(r) = pending & … })
```

**`history_position`:**

| Antes | Depois |
|-------|--------|
| `ANY ii WHERE hist(ii) = tt` | `nn := hist~(tt)` (única, se injetora) |

Na `History_i` / `Blablacar_i`, isso vira `WHILE` do menor índice ao maior (equivalente a `min` no carrier `1..N`).

### Pegadinha
`min(S)` com `S` vazio. A abstrata tinha guarda `#rq.(…)` / `PRE`; o concreto precisa do mesmo `IF`/`PRE` antes do `min`.

---

## 9. CHOICE e SELECT

### O que é
- `CHOICE S OR T END` — executa S **ou** T.
- `SELECT P THEN S WHEN Q THEN T ELSE U END` — escolhe ramo cuja guarda vale (pode haver várias).

### Conversão mínima
Fixar uma política: ordem de prioridade, `IF/ELSIF`, ou condição que deixe só um ramo verdadeiro.

```b
CHOICE inc OR skip END
  →
inc          /* política: sempre incrementa quando permitido */
```

### Na v2
Pouco uso explícito de `CHOICE`; o papel aparece no `IF` defensivo `ok`/`failed` e nos ramos “lotou / não lotou” do accept (isso é determinístico: a guarda decide um ramo só).

### Pegadinha
Refinar `CHOICE S OR T` só para `S` é ok **se** `S` for sempre permitido quando o `CHOICE` era; se `T` cobria casos que `S` não cobre, a PO quebra.

---

## 10. Guards e PRE

### O que é
- `PRE P THEN S END` — contrato: só chame se `P`.
- Guarda em `IF` / `SELECT` — controle de fluxo.

### Por que importa no refinamento
Assinatura igual; a implementação **não leva `PRE` para o C** (aula 15): o código assume chamada válida **ou** vocês revalidam (programação defensiva).

### Na v2 — defensiva
Mutações retornam `REPORT = {ok, failed}`:

```b
rr <-- register(uu) =
  IF … THEN rr := ok || … ELSE rr := failed END
```

Assim a interface C (“burra”) pode chamar sempre e ler o status.

### Pegadinha
Na `_i`, chamar operação importada **fora** da pré-condição dela gera PO falsa (“operação chamada ilegalmente”). Por isso `Blablacar_i` consulta `u_user_exists` / `t_trip_exists` (e análogos) antes de mutar. A fachada também expõe `user_exists` / `trip_exists` / `request_exists` para a UI enumerar o carrier concreto.

---

## 11. Invariantes (máquina vs laço)

### Invariante de máquina
Propriedade **sempre** verdadeira nos estados observáveis (após init e após cada op).

Exemplos v2: `occupation ≤ seats`, `open ⇒ occupation < seats`, motorista ≠ passageiro.

### Invariante de laço (+ variante)
Só dentro do `WHILE` (aula de loops):

```b
WHILE ii <= 20 DO
  …
INVARIANT ii : 1..21 & !jj.(jj : 1..(ii-1) => u_flag(jj) = FALSE)
VARIANT 21 - ii
END
```

- **Invariante:** o que já foi processado está correto.
- **Variante:** natural que diminui → termina.

### Pegadinha
Variante que não é ≥ 0 ou não desce em todo passo → PO de terminação falha.

---

## 12. Invariante de ligação (gluing)

### O que é
Predicado que diz: **estado concreto representa estado abstrato**.

No Event-B: *gluing invariant*. No B: cláusula `INVARIANT` do refinement/implementation misturando variáveis abstratas e concretas.

```mermaid
flowchart TB
  subgraph abs ["Estado abstrato"]
    uset[u_users]
    uver[u_verified]
  end
  subgraph glue ["Invariante de ligação"]
    L1["u_users = u_flag~ TRUE"]
    L2["u_verified = u_users <| u_verified_arr"]
  end
  subgraph conc ["Estado concreto"]
    flag[u_flag]
    varr[u_verified_arr]
  end
  uset --- L1
  L1 --- flag
  uver --- L2
  L2 --- varr
```

### Forma típica

```text
I_abstrata  ∧  tipagem_concreta  ∧  ligação(abstrato ↔ concreto)
```

### Receitas prontas (v2)

| Abstrato | Concreto | Ligação |
|----------|----------|---------|
| conjunto `S` | `flag` | `S = flag~[{TRUE}]` |
| `f : S --> T` | `f_arr` total | `f = (S <| f_arr)` |
| `seq` / `1..n >-> E` | `arr` + `n` | `seq = (1..n) <| arr` |
| fachada monolítica | peças importadas | `users = u_users & trips = t_trips & … & hist = h_hist` |

### Exemplo composto — `Blablacar_i`

```b
users = u_users &
verified = u_verified &
…
history_len = h_history_len &
hist = h_hist
```

A fachada **não guarda** cópia paralela na `_i`: o significado dela **é** o estado das importadas (padrão RobustFifo da aula 15).

### O que a PO exige (intuição)
Partindo de estados ligados, a op concreta deve:
1. preservar tipagem + ligação;
2. produzir saídas compatíveis com **alguma** execução abstrata válida da mesma op.

### Pegadinha
Renomear variável concreta e esquecer de atualizar a ligação; ou ligar `hist = h_arr` **sem** restringir a `1..h_history_len`.

---

## 13. Refinamento de dados vs de comportamento

| | Dados | Comportamento / não-determinismo |
|--|-------|-----------------------------------|
| **Pergunta** | Como guardo o estado? | Qual execução escolho? |
| **Muda** | variáveis + ligação | corpo das ops (`ANY`→`min`, etc.) |
| **Não muda** | assinatura | assinatura |
| **Onde na v2** | `Users_i`, `Trips_i`, … | `BlablacarR` (`auto_accept`, `history_position`) |

Podem ocorrer no **mesmo** arquivo (muitas vezes na `_i`), ou separados (v2: comportamento no topo, dados nas peças).

**Refinamento de “eventos” (Event-B):** merge/split de eventos, guards mais fortes, etc. No B clássico o análogo é: mesma operação, guarda/implementação mais determinada, sem mudar a interface externa.

### Pegadinha
“Fortalecer demais” a guarda no concreto (recusar casos que a abstrata aceitava) **quebra** refinamento. Defensiva com `failed` na abstrata **já** modela a recusa — aí o concreto pode espelhar.

---

## 14. O que a IMPLEMENTATION pode / não pode

### Permitido (traduzível — aula 15)
- `x := E`, `S; T`, `IF`, `CASE`
- `WHILE` + `INVARIANT` + `VARIANT`
- `VAR … IN … END`
- Chamadas a ops de máquinas `IMPORTS` / consultas `SEES`
- `CONCRETE_VARIABLES`, `VALUES` (ctx)

### Proibido / não traduz
- `ANY`, `CHOICE`, `PRE` (na ops da `_i`)
- `||` paralelo abstrato (use `;`)
- Conjuntos “matemáticos” como tipo de variável concreta sem biblioteca
- Carriers sem `VALUES` no ctx_i (mesmo já iguais no `PROPERTIES`)

### Por que isso gera C
Cada construto permitido tem tradução óbvia (`WHILE`→`while`, array→`array[]`, enum→`enum`). O Atelier-B só emite código da cadeia de **implementações**.

---

## 15. Como Atelier-B e ProB validam

| Ferramenta | O que faz bem | O que não substitui |
|------------|---------------|---------------------|
| **ProB** | Anima a **MACHINE** abstrata; acha contraexemplos de invariante; valida cenário | Não prova refinamento completo MACHINE↔`_i` |
| **Atelier-B** | Type-check; gera **obrigações de prova** (init, ops, ligação, loops, chamadas legais) | Não anima como ProB; POs podem ficar pra argumentar na oral |

### Ordem mental de validação (v2)
1. Animar `Blablacar.mch` no ProB (`rr = ok` / `failed`).
2. Atelier-B: `ctx` → `ctx_i`.
3. Cada peça: `Users`→`Users_i`, …, `History`→`History_i`.
4. `Blablacar`→`BlablacarR`→`Blablacar_i`.
5. Traduzir → compilar `Main.c`.

### Pegadinhas de PO frequentes
- Ligação não estabelecida na **inicialização** (arrays não zerados).
- Loop sem variante.
- `min` com conjunto vazio.
- Chamada importada fora da pré-condição.
- Assinatura diferente entre camadas (proibido).

---

## 16. Tabela-resumo para cola mental

| Construto abstrato | Concreto mínimo | Ligação típica | Exemplo v2 |
|--------------------|-----------------|----------------|------------|
| `S <: A` | `flag : A --> BOOL` | `S = flag~[{TRUE}]` | `u_users` / `u_flag` |
| `f : A --> B` (total) | `f_arr : A --> B` | `f = f_arr` | arrays no carrier |
| `f : S --> B` (parcial) | `f_arr` total + `S` | `f = (S <| f_arr)` | `u_verified`, `t_driver` |
| `r : A <-> B` | matriz / lista de pares | igualdade por compreensão | pouco direto; loops em Requests |
| `seq` / `1..n >-> E` | `arr` + `n` | `seq = (1..n) <| arr` | `h_hist` / `h_arr` |
| `ANY x WHERE P` | `x := min({y \| P})` | execução ⊆ abstrata | `auto_accept` |
| `CHOICE` / multi-guarda | `IF` com prioridade | um ramo permitido | ramos lotou/não |
| `PRE` | some no C; ou defensiva | contrato na abstrata | `ok`/`failed` |

---

## 17. Checklist pré-prova

- [ ] Sei dizer por que existe `REFINEMENT` entre MACHINE e IMPLEMENTATION.
- [ ] Sei escrever ligação conjunto↔flag e função parcial↔array.
- [ ] Sei transformar `ANY` em `min` e justificar com Allocate.
- [ ] Sei o que vai no invariante de `WHILE` e o que é variante.
- [ ] Sei que assinatura das ops **não muda**.
- [ ] Sei o que a `_i` não pode usar (`ANY`, `PRE`, …).
- [ ] Sei o papel de `VALUES` no ctx para gerar código.
- [ ] Consigo apontar na v2: onde tirou `ANY`, onde virou array, onde está o gluing da fachada.

---

## Referências rápidas no workspace

- Aulas: `DIM0516-.../materias/aula11-DataRefinement_-_2pp.pdf`, `aula12-RefinementOfNonDeterminism_-_2pp.pdf`, `aula15-Implementation_-_2pp.pdf`
- Exemplos do curso: `Allocate`/`AllocateR`, Jobshop arrays, RobustFifo `IMPORTS`
- Esta pasta: `Users.mch`↔`Users_i.imp`, `History.mch`↔`History_i.imp`, `Blablacar.mch`↔`BlablacarR.ref`↔`Blablacar_i.imp`

*Guia alinhado à v2 do BlaBlaCar — para estudo; não substitui animar no ProB nem fechar POs no Atelier-B.*
