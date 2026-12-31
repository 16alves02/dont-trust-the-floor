# WAYFARER.

**Explore. Restore. Build your place in the world.**

Jogo cozy de exploração, recolha, crafting e construção para o Roblox, feito em Luau com Rojo. Cada jogador chega à sua ilha procedural, recolhe materiais, constrói o seu cantinho e restaura o farol em três fases. Depois abre-se a expedição a Verdant Reach e as visitas a ilhas de outros jogadores do mesmo servidor.

Sem grind diário, sem timers de energia, sem pay-to-win. O progresso vem de explorar e terminar projetos, ao ritmo de cada um: voltar passado um mês não faz perder nada.

> **Estado: IN DEVELOPMENT.** O jogo **não está publicado no Roblox**, por isso ainda **não dá para jogar no telemóvel**. Para testar, abre o ficheiro compilado no Roblox Studio no PC e carrega em Play (ver [Como testar](#como-testar)). Publicar e ativar monetização precisam de aprovação explícita do dono e ainda não aconteceram.
>
> Nota: este repositório ainda se chama `dont-trust-the-floor` (nome antigo). A mudança para `wayfarer` é manual, nas Settings do GitHub, e está pendente.

## O que é

- **Ilha pessoal procedural** por jogador: costa, erva, colina, abrigo, doca e barco, vegetação, caminhos de pedra com lanternas e pontos de descoberta, gerada por código, sem assets externos. Luz dourada de fim de tarde e HUD em tons coral e dourado.
- **Recolha** de driftwood, stone e fiber (e conchas na costa), com respawn e validação no servidor. Kit inicial e boas-vindas para a primeira sessão não começar do zero.
- **Crafting**: plank, rope, stone brick e lantern.
- **Construção**: workbench, storage chest, lantern post, path stone, fence, herb garden, copper fountain, fogueira social e sino de conchas, com pré-visualização fantasma, snap à grelha e validação de limites, sobreposição e zonas reservadas. Remover devolve metade dos materiais.
- **Farol em três fases** de materiais, com luz visível no fim. A base restaurada desbloqueia a expedição.
- **Verdant Reach**: ilha de expedição partilhada, com recolha cooperativa de copper e herbs, ruínas, musgo e trepadeiras.
- **Diário e missões**: 6 descobertas e 6 missões, com recompensas de recursos e cosméticos ganháveis, atribuídas uma só vez no servidor.
- **Pesca na doca** ao fim da tarde, com raridade do peixe escrita em texto, e coleção de conchas, sem pressão nem recompensas por obrigação diária.
- **Detalhes vivos**: atmosfera dinâmica do dia, micro-biomas, pontos de interesse escondidos, ilhas no horizonte que se revelam com as fases do farol, plantar rebentos, lugares na fogueira, livro de visitas e memórias do diário com datas.
- **Visitas multiplayer**: servidor pensado para um máximo de **8 jogadores**, uma ilha por jogador. Navegar até à ilha de outro só com permissão do dono, e ajudar a recolher ou restaurar só se o dono ativar essa opção. Não há trading.
- **Cosméticos ganháveis** a jogar. O modelo pensado é free-to-play com cosméticos premium opcionais no futuro, nunca vantagens de gameplay. Hoje nada é comprável: não existem product IDs e a allowlist do servidor está vazia.

## Como jogar

1. Segue a barra de objetivo no topo do ecrã: ela diz sempre o passo seguinte e o custo.
2. Recolhe driftwood, stone e fiber junto aos nós de recursos, usando o prompt de interação quando te aproximas.
3. Faz crafting de plank, rope, stone brick e lantern nos painéis do HUD.
4. Restaura o farol nas três fases. Na última, a luz acende.
5. Constrói na tua ilha: escolhe a estrutura, posiciona com a pré-visualização (rodar com **R** ou no botão Rotate) e confirma. Sítios inválidos aparecem a vermelho e são recusados pelo servidor.
6. Com a base do farol restaurada, navega até Verdant Reach para copper, herbs e descobertas do diário.
7. No painel de visitas, decide se a tua ilha aceita visitas e se os convidados podem ajudar. Para visitar, escolhe um jogador que tenha as visitas abertas.

## Como testar

### Opção rápida: ficheiro compilado no Studio (PC)

Abre `wayfarer.rbxlx` no Roblox Studio e carrega em **Play**. Nasces na tua ilha virado para o farol. É a forma de testar sem configurar ferramentas.

### Opção de desenvolvimento: Rojo

Pré-requisitos: [Roblox Studio](https://create.roblox.com/) e as ferramentas fixadas em `aftman.toml` (Rojo 7.4.4 e Lune 0.8.9). Com [Aftman](https://github.com/LPGhatguy/aftman), na raiz do repositório:

```bash
aftman install
rojo serve default.project.json
```

Depois, no Studio, cria uma experiência **Baseplate** nova (ou abre o teu place de teste), abre o plugin do Rojo, carrega em **Connect** e depois em **Play**.

Para gerar o ficheiro compilado sem o plugin:

```bash
rojo build default.project.json -o wayfarer.rbxlx
```

### Testes automáticos (Lune)

```bash
lune run tests/run_tests.lua
```

No `main` atual são **115/115** testes a passar: inventário, custos de crafting, validação de colocação (limites, sobreposição, zonas reservadas, valores forjados), sanitização e migração de perfil, recibos e regressões da auditoria. A verificação completa, incluindo compilação de todo o Luau e build Rojo, é:

```bash
sh scripts/check.sh
```

(requer `lune`, `rojo` e `luau-compile` no PATH, ou as variáveis `LUNE`, `ROJO` e `LUAU_COMPILE` a apontar para eles.)

### Testes que só o Studio confirma

Multiplayer e visitas: **Test > Start** com 2 jogadores no Studio. Persistência: só numa experiência de teste privada, com **Game Settings > Security > Enable Studio Access to API Services** ativo nesse place de teste, entrar, sair e voltar a entrar. Nunca testar contra dados de produção. A checklist manual completa está em [docs/TESTING.md](docs/TESTING.md).

## Acessibilidade

- HUD responsivo pensado para rato, touch e comando, com alvos de toque grandes e sem depender de hover.
- Informação importante em texto e números, não só em cor: custos, objetivos, contagens e estados aparecem escritos.
- Sem flashes intensos nem screen shake intencional.
- Inventário com filtros para encontrar itens depressa.

Em revisão no [PR #10](https://github.com/16alves02/dont-trust-the-floor/pull/10) (ainda não merged): tutorial passo a passo, bússola com marcador de objetivo e distância, painel de ajuda e definições de acessibilidade guardadas no perfil (tamanho de texto de 90% a 130%, alto contraste, reduzir movimento, legendas e pistas visuais), entre 32 melhorias com 215/215 testes Lune. Nada disto está ainda no `main`.

## Segurança e privacidade

- O cliente só envia pedidos. O servidor é a autoridade sobre inventário, crafting, construção, progresso, descobertas, missões, cosméticos e estado guardado.
- Cada RemoteFunction valida tipos, identificadores permitidos, números finitos (NaN e infinito recusados), distância à ação, propriedade da ilha e das estruturas, permissões de visita e de ajuda, custos e ritmo de pedidos. As posições de construção são locais à ilha e o servidor recalcula as posições no mundo a partir da ilha do próprio jogador.
- Perfis guardados são tratados como não confiáveis e sanitizados ao carregar. Persistência com DataStoreService: perfil versionado com migração, session locking, retries limitados, autosave e gravação ao sair e ao fechar o servidor. Se o carregamento falhar, a sessão joga com perfil temporário e nunca sobrescreve os dados guardados.
- Recibos de compras (lógica preparada, nada ativo): decisões idempotentes e só para produtos da allowlist, que está vazia. Sem product IDs, nada pode ser comprado nem atribuído.
- Analítica apenas agregada, sem nomes, chat ou texto livre. Não há segredos neste repositório.
- Detalhes em [docs/SECURITY.md](docs/SECURITY.md) e [docs/MONETIZATION.md](docs/MONETIZATION.md).

## Estado e próximos passos

**IN DEVELOPMENT, não release-ready.** Implementado e coberto por testes automáticos: a lógica pura (inventário, crafting, colocação, perfil, recibos). Implementado mas **NOT-VERIFIED** fora do Studio: geração das ilhas, prompts de recolha, HUD e pré-visualização, persistência DataStore, multiplayer e permissões, comportamento em touch e comando, e desempenho em dispositivos fracos. Ou seja: Studio, dispositivos, multiplayer e persistência ainda precisam de verificação real antes de qualquer afirmação de lançamento.

Trabalho em aberto:

- [PR #10](https://github.com/16alves02/dont-trust-the-floor/pull/10): 32 melhorias (tutorial, bússola, acessibilidade, anti-exploit, backup de save), 215/215 testes Lune, por rever e aprovar.
- O PR #9 (28 melhorias) já está merged no `main` e toca ficheiros comuns com o #10, por isso o #10 vai precisar de rebase antes do merge.
- Renomear o repositório para `wayfarer` nas Settings do GitHub (manual).

Próximos passos, por ordem:

1. Playtest no Roblox Studio no PC (ficheiro compilado, Play) e correções do que aparecer.
2. Verificar multiplayer com 2 jogadores, permissões de visita e persistência em place de teste privado.
3. Testar touch, comando e desempenho, seguindo [docs/TESTING.md](docs/TESTING.md) e [docs/RELEASE-CHECKLIST.md](docs/RELEASE-CHECKLIST.md).
4. Só depois, e com aprovação explícita: publicar como experiência privada, e mais tarde decidir página, cosméticos premium e monetização. Nada disso está feito nem autorizado por este README.

## Tecnologia e estrutura

Roblox Studio e plataforma Roblox, Luau, Rojo (sincronização filesystem para DataModel), Lune (testes fora do Studio), Git e GitHub. Sem packages nem frameworks externos.

```text
.
├── default.project.json   Mapeamento Rojo
├── aftman.toml            Versões fixadas de Rojo e Lune
├── src/
│   ├── client/            HUD, painéis, pré-visualização (só apresentação)
│   ├── server/            Gameplay autoritativo, mundo, persistência
│   └── shared/            Config, lógica pura, esquema de perfil (testado)
├── tests/
│   └── run_tests.lua      Testes Lune dos módulos puros
├── scripts/
│   └── check.sh           Testes + compilação Luau + build Rojo
└── docs/                  Design, técnico, economia, segurança,
                           monetização, testes, roadmap e operações
```

Documentação: [GAME-DESIGN](docs/GAME-DESIGN.md) · [TECHNICAL-DESIGN](docs/TECHNICAL-DESIGN.md) · [PRODUCT](docs/PRODUCT.md) · [ECONOMY](docs/ECONOMY.md) · [SECURITY](docs/SECURITY.md) · [MONETIZATION](docs/MONETIZATION.md) · [TESTING](docs/TESTING.md) · [AUDIT](docs/AUDIT.md) · [IDEAS](docs/IDEAS.md) · [ROADMAP](docs/ROADMAP.md) · [RELEASE-CHECKLIST](docs/RELEASE-CHECKLIST.md) · [OPERATIONS](docs/OPERATIONS.md)

As branches históricas dos protótipos anteriores estão preservadas sem alterações, para referência. O desenvolvimento atual faz-se no `main` e em branches a partir dele, com merge só depois de revisão e aprovação.
