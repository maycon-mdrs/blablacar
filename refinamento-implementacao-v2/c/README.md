# Interface C + UI (v2)

## Regras (PDF / aula)

- **C do sistema:** gerado **automaticamente** pelo Atelier-B (`Translate`). Não editar.
- **Manual:** só `Main.c` e a UI/ponte.
- `Main` inclui **apenas** a fachada (`Blablacar.h`). Não chamar `Users.h` / `Trips.h` / … (burlaria o `Blablacar_i`).
- Interface **burra:** sem lógica de verificação; a defensiva está nas ops B.

```text
HTML/JS  →  bridge/server.py  →  blablacar_cli.exe --cli  →  Blablacar__*
```

## Build

```powershell
cd refinamento-implementacao-v2\c
powershell -ExecutionPolicy Bypass -File .\build.ps1
.\blablacar_cli.exe --demo
```

- Sem artefatos reais em `generated/Blablacar.h`: usa **stub** (`generated/stub/`).
- Com Translate: copie `.c`/`.h` para `generated/` e recompile (ver [`generated/README.md`](generated/README.md)).

## UI

```powershell
py -3 .\bridge\server.py
# abrir http://127.0.0.1:8765/
```

A ponte mantém **um** processo `--cli` (estado persistente). Cada `POST /op` vira uma linha JSON no stdin do Main.

### UI de demonstração (única superfície)

Há só o shell de produto (`index.html` + `product.js`):

- página inicial com visão geral e métricas;
- páginas **Usuários**, **Viagens**, **Pedidos** e **Histórico**;
- modais para criar usuário/viagem/pedido;
- cards com ações; a fachada decide `ok`/`failed` (UI não esconde botões por papel);
- perspectiva local (`uu`) só como argumento das ops;
- atividade técnica em modal separado.

### Como a UI “lista” entidades (sem `list_*`)

O B não devolve conjuntos pela fachada. Em vez disso a fachada expõe:

- `user_exists(uu)`, `trip_exists(tt)`, `request_exists(rq)` → `BOOL`

No carrier concreto do stub/impl (`1..32`), a UI **varre** os ids, pergunta `*_exists` e monta os cards só para quem a máquina diz que existe. Depois usa as queries já existentes (`get_driver`, `get_trip_status`, …).

Isso não é validação de negócio: é descoberta de estado. Após F5, se o processo CLI ainda estiver vivo, **Atualizar** rediscobre o mesmo estado.

## Ajuste típico pós-Translate

Se os nomes no `.h` gerado diferirem (`Blablacar__REPORT` vs `Blablacar_ctx__REPORT`, etc.), ajuste só `Main.c` (e, se preciso, o stub deixa de ser usado).
