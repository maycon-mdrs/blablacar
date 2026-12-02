# Refinamento + implementação — versão 2

Entrega 2 enxuta (em relação à v1):

- Topo: `Blablacar → BlablacarR → Blablacar_i`
- `Blablacar_i` importa **Users**, **Trips**, **Requests**, **History**
- Componentes: `M → _i` (sem `*R` intermediário)
- Mutações defensivas: `REPORT = {ok, failed}`

A raiz do repositório permanece a especificação abstrata da entrega 1. Trabalhe nesta pasta.

Ver também: [`docs/plano-refinamento-implementacao.md`](docs/plano-refinamento-implementacao.md), [`docs/decisoes/02-refinamento-estruturado.md`](docs/decisoes/02-refinamento-estruturado.md), [`docs/atelier-b.md`](docs/atelier-b.md).

Comparação com [`../refinamento-implementacao-v1`](../refinamento-implementacao-v1): a v1 tinha `UsersR`/`TripsR`/`RequestsR`/`HistoryR`; a v2 mantém History, mas sem os `*R` dos componentes.
