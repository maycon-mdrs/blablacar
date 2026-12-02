# Entregas — MACHINE abstrata (ProB)

Documentação incremental da especificação B do sistema de caronas. Os artefatos executáveis são [`Blablacar_ctx.mch`](../../Blablacar_ctx.mch) (sets, constantes e propriedades) e [`Blablacar.mch`](../../Blablacar.mch) (estado e operações, com `SEES Blablacar_ctx`). Cada entrega descreve o **range** do [README](../../README.md) coberto e o que entra no modelo.

> Ver também: [descrição informal](../descricao-informal.md), [visão do modelo](../visao-do-modelo.md), [como ler o B deste projeto](../como-ler-o-b.md), [decisões de arquitetura](../decisoes/) — em especial [01 - máquina de contexto](../decisoes/01-maquina-de-contexto.md) e [02 - refinamento estruturado](../decisoes/02-refinamento-estruturado.md) — e o [plano de refinamento/implementação](../plano-refinamento-implementacao.md) (entrega 2).

## Índice

| Entrega | Documento | Range (README) | Status do modelo |
|---------|-----------|----------------|------------------|
| **E1** | [01-usuarios-criar-viagem.md](01-usuarios-criar-viagem.md) | §§1–2 | Implementado (`register`/`verify_user`/`set_score`/`create_trip` com corpo real) |
| **E2** | [02-pedido-aceitar-recusar.md](02-pedido-aceitar-recusar.md) | §§3–4 | Implementado (`request_ride`/`accept_request`/`refuse_request`/`auto_accept_fitting`) |
| **E3** | [03-cancelamentos.md](03-cancelamentos.md) | §5 | Implementado (`cancel_request`/`cancel_trip`) |
| **E4** | [04-iniciar-concluir-consultas.md](04-iniciar-concluir-consultas.md) | §§6–9 | Implementado (`start_trip`/`finish_trip`, histórico `hist`/`history_len`, consultas escalares) |

## Template de documento de entrega

Cada arquivo `0N-nome.md` segue esta estrutura:

1. **Range** — seções do README cobertas
2. **SETS / CONSTANTS** — tipos e constantes desta entrega
3. **VARIABLES** — estado novo
4. **INVARIANT** — invariantes do range (texto + B)
5. **OPERATIONS** — assinatura e pré-condições; corpo `skip` enquanto abstrato
6. **Fora de escopo** — o que fica para a próxima entrega
7. **Checklist ProB** — o que animar / checar nesta entrega

## Antes de animar no ProB2-UI

1. **`MAXINT` ≥ 20** — no ProB, `NAT` é `0..MAXINT` (não “todos os naturais”). O padrão costuma ser baixo (ex.: 3). Com `max_seats = 8` e preços como `10`, prefira `MAXINT` ≥ 20 nas preferências; senão `create_trip` e afins ficam desabilitados ou quebram a pré-condição.
2. **`set_score` e `min_score`** — `register` inicia `score = 0`. Hoje o contexto usa `min_score = 0`, então dá para pedir carona sem subir a nota. Se subir `min_score` depois, use `set_score(u, n)` com `n ≥ min_score` antes de `request_ride`.

Cenário completo sugerido: ver [visão do modelo §4](../visao-do-modelo.md#4-caminho-da-apresentação).

## Convenção B

As entregas E1–E4 estão implementadas com corpos reais em [`Blablacar.mch`](../../Blablacar.mch) (sem `skip`).

### Programação defensiva (entrega 2)

Mutações retornam `rr : REPORT` (`ok` / `failed`) em vez de `PRE` forte. Ex.: `rr <-- register(uu)`. Na animação ProB, confira `rr = ok` no cenário feliz e `rr = failed` em chamadas inválidas.

### Assinaturas concretas

Parâmetros e retornos de operações são **sempre escalares** (elementos de sets, `NAT`, `BOOL`, enums). **Não** se usam conjuntos, sequências, relações nem tuplas na assinatura.

- Consultas que “listariam” elementos viram predicados ou acesso por índice, por exemplo `bb <-- is_accepted_on(t, u)` e `tt <-- history_at(i)`.
- Vários atributos de um mesmo objeto → uma operação por atributo (`get_driver(t)`, `get_origin(t)`, …), não um único retorno composto.
