# Decisão 02 — Refinamento estruturado (R nos dois níveis)

## Status

Aceita.

## Contexto

A entrega 1 fechou a especificação abstrata em [`Blablacar.mch`](../../Blablacar.mch) + [`Blablacar_ctx.mch`](../../Blablacar_ctx.mch). A entrega 2 exige refinamento até implementação, geração automática de C e interface de interação. O PDF do projeto pede interface “burra” e uma das abordagens discutidas em sala para chamadas válidas (defensiva ou consultas de pré-condição). A aula 15 (RobustFifo) mostra implementação por `IMPORTS` com contextos `_ctx` / `_ctx_i`.

## Decisão

1. **Árvore com refinamentos nos dois níveis:**
   - Topo: `Blablacar → BlablacarR → Blablacar_i`
   - Componentes importados por `Blablacar_i`: `Users`, `Trips`, `Requests`, `History`, cada um com `M → R → _i`
   - Contexto: `Blablacar_ctx → Blablacar_ctx_i` (`VALUES`)

2. **Programação defensiva** nas mutações da fachada: retorno `REPORT = {ok, failed}` (estilo RobustFifo), para a `Main.c` não validar regra de negócio.

3. **Histórico como componente `History` separado** (não embutido em `Trips`).

4. **Estado completo permanece em `Blablacar`** (padrão RobustFifo); os componentes realizam esse estado na implementação via invariante de ligação.

Roteiro detalhado: [`../plano-refinamento-implementacao.md`](../plano-refinamento-implementacao.md).

## Motivos (resumo)

1. Alinha a entrega 2 ao exemplo RobustFifo da disciplina (`IMPORTS`, `_ctx_i`, interface C).
2. `BlablacarR` no topo deixa explícito o passo de remoção de não-determinismo (`ANY`) pedido nas aulas de refinamento.
3. `*R` nos componentes isola o refinamento de dados (sets/funções → arrays).
4. Defensiva `ok`/`failed` satisfaz o requisito da interface burra sem ops `can_*` extras.
5. `History` separado isola o `ANY` de `history_position` e o append no `finish_trip`.

## Consequências

- Mutações em `Blablacar` passam a `rr <-- op(...)`; animação ProB checa `rr = ok`.
- Novos arquivos `.mch` / `.ref` / `.imp` no repositório (ver inventário no plano).
- `Blablacar_ctx` ganha `REPORT` e `max_hist`; `Blablacar_ctx_i` fixa carriers finitos.
- A fachada abstrata continua animável sozinha; componentes entram de fato na cadeia a partir de `Blablacar_i`.

## Alternativas consideradas

- **Só `Blablacar → Blablacar_i` sem `R`:** válido no B, mas esconde o passo de refinamento na apresentação.
- **Consultas `can_*` em vez de defensiva:** rejeitada em favor do padrão RobustFifo escolhido pelo grupo.
- **Histórico dentro de `Trips`:** rejeitado para manter o componente de histórico independente.
