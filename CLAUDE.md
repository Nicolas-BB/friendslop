# friendslop — instruções para agentes

Jogo cooperativo em que funcionários atrapalhados de uma agência filmam o caos de uma missão e montam um comercial para o cliente. O jogo se chama **PostIt** (ME1-B); `friendslop` é o nome do repositório e da pasta onde o jogo guarda as configurações (TC4-A). Godot 4.8, GDScript, renderizador Compatibility, física Jolt.
Repo: `Nicolas-BB/friendslop` (público; remote `git@github-mine:Nicolas-BB/friendslop.git`). Os commits usam o e-mail anônimo do GitHub (Y1-A): conferir com `git config user.email` antes do primeiro commit num clone novo.

## Fontes da verdade
- **Decisões:** `docs/decisoes.md`. Não rediscutir o que já foi decidido.
- **Estilo visual:** `docs/identidade-visual.md`. Ler antes de criar ou mudar objeto, cenário, boneco ou tela.
- **Sons:** `docs/sons.md`. De onde vem cada um e a licença (só CC0).
- **Planejamento:** `docs/afazeres.md` (G3-B). Este projeto não usa o Linear, nem para issues nem para espelhar os docs: é uma exceção à regra global e vale só aqui.

## Fase atual
O protótipo para um jogador terminou e foi aprovado em 2026-12-30. Agora: **multiplayer**, começando por dois jogadores mexendo no mesmo objeto.

## Como trabalhar com o usuário
- Siga a skill **`modo-de-trabalho`** e as regras globais do usuário.
- **Abrir o jogo para o usuário testar** sempre que houver algo novo para ver, sem esperar que ele peça. É uma exceção à regra global de não rodar o servidor de desenvolvimento e vale só aqui.
- **Releases:** o agente publica, só depois do OK do usuário para aquela versão (Y3-B, exceção à regra global). A tag é `v` mais o `config/version` do `project.godot`, e o commit precisa estar na `main` com o CI verde: `gh release create vX.Y.Z --target main --generate-notes`. O GitHub gera o `.exe` e completa as notas com o `.github/release-como-jogar.md`, que deve acompanhar as mudanças de teclas e de regras.

## Regras do jogo que guiam o código
- **A física é o elemento central:** bonecos balançam ao andar, inclusive as mãos em primeira pessoa, e os objetos do ambiente são interagíveis.
- **Os jogadores são os atores:** não há ator controlado pelo computador.
- **A gravação é um replay** (D3-B), nunca vídeo real. Tudo o que precisa aparecer num trecho entra no grupo `recorded`; o que nunca se move entra no grupo `scenery`.
- **O anfitrião decide a física dos objetos** (R1-A). Cada PC calcula só o próprio boneco.

## Comandos
O executável é o `Godot_v4.8-stable_win64_console.exe`.
- Importar depois de criar arquivos: `<godot> --headless --path . --import`
- Abrir o jogo: `<godot> --path .`
- Testar a rede num PC só: abrir o jogo duas vezes, criar a sala numa janela e entrar pela lista na outra. Para simular o atraso da internet, `<godot> --path . -- --lag=50` (em ms, no que aquela janela envia)
- Mudou o que passa pela rede? Subir `config/version` no `project.godot`, para versões diferentes não entrarem na mesma sala (U6-A)
- Testes: `<godot> --headless --fixed-fps 60 --path . -s res://addons/gut/gut_cmdln.gd` (um arquivo só: acrescentar `-gselect=<nome>`)
- Formatação e lint, com o Python: `gdformat game tests` e `gdlint game tests` (instalar: `py -m pip install -r requirements-dev.txt`)

Os testes ficam em `tests/`. Os que jogam na sala estendem `RoomTest`, que cria uma sala nova para cada teste. O CI roda formatação, lint, testes e uma exportação de teste do `.exe` em todo PR. A `main` é protegida (Z1): o merge exige o check `ci` verde e a branch em dia com a `main`. Não propor CodeQL, pr-title nem Dependabot.
