# Refinamento + implementação — versão 2

Entrega 2 enxuta (em relação à v1):

- Topo: `Blablacar → BlablacarR → Blablacar_i`
- `Blablacar_i` importa **Users**, **Trips**, **Requests**, **History**
- Componentes: `M → _i` (sem `*R` intermediário)
- Mutações defensivas: `PRE` (tipagem) + `IF` → `REPORT = {ok, failed}`
- Contexto: carriers `0..N` (C4B / `min`), testemunhos `user0`/`trip0`/… `= 0`, `VALUES` no `ctx_i`

A raiz do repositório permanece a especificação abstrata da entrega 1. Trabalhe nesta pasta.

Documento único atualizado: [`DOCUMENTACAO-COMPLETA.md`](DOCUMENTACAO-COMPLETA.md).

## Documentação

| Documento | Para quê |
|-----------|----------|
| [`docs/passo-a-passo-abstrato-concreto.md`](docs/passo-a-passo-abstrato-concreto.md) | **Comece aqui:** o que mudou em cada camada e por quê (X abstrato → Y concreto) |
| [`docs/caminho-abstrato-ao-codigo.md`](docs/caminho-abstrato-ao-codigo.md) | Caminho MACHINE → REFINEMENT → IMPLEMENTATION → C (o que manteve/mudou e por quê) |
| [`GUIA-ABSTRATO-PARA-CONCRETO.md`](GUIA-ABSTRATO-PARA-CONCRETO.md) | Guia de estudo (padrões: conjuntos→arrays, `ANY`→`min`, gluing, …) |
| [`docs/plano-refinamento-implementacao.md`](docs/plano-refinamento-implementacao.md) | Árvore de artefatos e partição Users/Trips/Requests/History |
| [`docs/decisoes/02-refinamento-estruturado.md`](docs/decisoes/02-refinamento-estruturado.md) | Decisão arquitetural da v2 (sem `*R` nos componentes) |
| [`docs/atelier-b.md`](docs/atelier-b.md) | Notas de uso do Atelier-B |
| [`docs/testes-e-validacao.md`](docs/testes-e-validacao.md) | Roteiro ProB/Atelier-B, C gerado e UI (caderno de resultados) |
| [`c/README.md`](c/README.md) | C na raiz (`Main` + Translate); `scripts/sync-atelier` + `scripts/build`; UI burra |

Comparação com [`../refinamento-implementacao-v1`](../refinamento-implementacao-v1): a v1 tinha `UsersR`/`TripsR`/`RequestsR`/`HistoryR`; a v2 mantém History, mas sem os `*R` dos componentes.
