# Interface C (entrega 2)

`Main.c` é a interface **burra**: só chama operações geradas pelo Atelier-B e imprime `ok`/`failed`. Não revalida regras de negócio.

## Como gerar e compilar

1. Abra o projeto no **Atelier-B** com toda a árvore (`Blablacar_ctx` … `Blablacar_i`, componentes e `*_i`).
2. Type-check / prove o necessário; **Translate** as implementações.
3. Copie os `.c` / `.h` gerados para esta pasta (ou aponte o include path para a pasta de tradução do Atelier-B).
4. Ajuste nomes de tipos em `Main.c` se a tradução usar prefixos diferentes (ex.: `Blablacar__REPORT` vs `Blablacar_ctx__REPORT`). Use os headers gerados como referência — o molde é o `Main.c` do RobustFifo da disciplina.
5. Compile junto com os `.c` gerados (e dependências `Users`, `Trips`, `Requests`, `History`).

## Cenário da demo

`register` → `verify` → `create_trip` → `request_ride` → `accept_request` → `start_trip` → `finish_trip` → consultas de histórico; depois um `register` duplicado para mostrar `failed`.
