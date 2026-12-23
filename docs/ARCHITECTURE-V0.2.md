# MVP 0.4 — Arquitetura técnica

## Objetivo
Um obby competitivo para 4–8 jogadores, com uma corrida de 180 segundos numa torre de seis fases. O servidor controla o estado, os participantes, as sabotagens, o progresso, a ordem de chegada e as recompensas. O cliente apresenta interface, sons e pedidos de interação.

## Estrutura Rojo

```text
ReplicatedStorage
└── Shared
    └── Config.lua

ServerScriptService
└── Server
    ├── Main.server.lua
    ├── RoundManager.lua
    ├── ArenaService.lua
    ├── EventService.lua
    ├── PlayerLifecycle.lua
    ├── DataService.lua
    └── EconomyService.lua

StarterPlayer
└── StarterPlayerScripts
    └── Client
        └── HUD.client.lua
```

## Ciclo de partida

`Waiting → Intermission → Countdown → Active → Results → Cleanup → Waiting`

- Waiting: aguarda 4 jogadores.
- Intermission: 10 segundos.
- Countdown: torre construída e participantes teletransportados; contagem de 3 segundos.
- Active: corrida de 180 segundos, ou até todos terminarem/saírem.
- Results: pódio e recompensas durante 10 segundos.
- Cleanup: eventos, ligações e arena são removidos; jogadores regressam ao lobby.

## Responsabilidades

### Main.server.lua
- Cria remotes: `State`, `Notify`, `Data`, `RequestData`, `Buy`, `UseEmote`, `SkipStageRequest`.
- Cria o lobby e remove o Baseplate/SpawnLocation do template para permitir quedas reais.
- Congela a lista de participantes no início da corrida.
- Mantém estado de vivos, checkpoints, chegadas, pódio e pedidos de skip.
- Valida o ciclo e coordena recompensas e salvaguardas de recuperação.

### RoundManager.lua
- Fonte única de verdade para estados e identificador monotónico da ronda.
- Valida transições e fornece `BeginRound`, `IsActive`, `GetState` e `GetRoundId`.

### ArenaService.lua
Constrói e destrói a torre:
1. Ponte Falsa: plataformas desaparecem 3 segundos; cooldown 5.
2. Lasers: lasers móveis; botão acelera-os; cooldown 8. Deteção de contacto por consulta espacial do servidor.
3. Plataformas Giratórias: botão inverte rotação; cooldown 5.
4. Escada/Onda de Choque: aviso visual/sonoro de 1 segundo e impulso radial; cooldown 5.
5. Labirinto: uma saída fecha 4 segundos; cooldown 8.
6. Reta Final: checkpoint intermédio e portal.

### EventService.lua
- Ligações e tarefas limitadas ao token da ronda.
- Invalida callbacks antes de cleanup.
- Desliga ligações, cancela tarefas e restaura propriedades temporárias.

### PlayerLifecycle.lua
- Uma ligação CharacterAdded por jogador.
- Carrega perfil e aplica cosméticos.
- Respawn durante a corrida devolve ao checkpoint; entradas a meio ficam no lobby.
- Teleportes validam personagem, Humanoid e HumanoidRootPart.

### EconomyService.lua
- Compras validadas no servidor e com debounce.
- Emotes limitados por cooldown.
- Recompensas de participação, pódio e conclusão idempotentes por jogador/ronda.

### DataService.lua
- Perfil: moedas, vitórias, itens possuídos e item equipado.
- UpdateAsync, retries e dirty-state.
- Em Studio, perfis temporários em memória; não há chamadas ao DataStore.
- Em servidores publicados, os dados são persistidos.
- Não existe session locking distribuído; é obrigatório antes de escalar a economia para produção.

### HUD.client.lua
- Timer, fase, moedas, vitórias e loja.
- Pedido inicial de perfil para evitar perder o primeiro RemoteEvent.
- Notificações globais e sons configurados.
- Títulos no chat moderno e botão de emote.
- Botão de Pular Fase só aparece se existir um Developer Product ID válido.

## Economia e monetização
- Moedas e vitórias nunca são aceites do cliente; o servidor calcula tudo.
- Loja de moedas só contém cosméticos.
- VIPGamePassId e SkipStageProductId começam a zero.
- VIP é cosmético. Pular Fase permanece desativado por conflito com o princípio de não pay-to-win.

## Remotes e payloads

- `State`: fase, tempo, ronda, jogadores, vivos, chegadas e texto auxiliar.
- `Notify`: mensagem textual; prefixos `[SFX:Alert]`, `[SFX:Fall]`, `[SFX:Explosion]` e `[SFX:Victory]` indicam o som local.
- `Data`: moedas, vitórias, itens possuídos, item equipado e catálogo.
- `RequestData`: pedido do cliente para sincronizar o perfil inicial.
- `Buy`: pedido de compra/equipamento de cosmético.
- `UseEmote`: pedido de emote, validado pelo servidor.
- `SkipStageRequest`: pedido de Developer Product; desativado enquanto o ID for zero.

## Invariantes
1. Só RoundManager altera o estado da ronda.
2. Só participantes vivos interagem com sabotagens.
3. O servidor valida proximidade e cooldown dos botões.
4. Callbacks de eventos não atuam depois de invalidado o token.
5. Cada participante recebe uma recompensa de participação no máximo uma vez por ronda.
6. Compras e recompensas são calculadas no servidor.
7. Perfil com falha de carregamento não é gravado sobre dados existentes.
8. Entradas tardias e respawns não criam novos participantes.

## Limites de validação
- Não foi executado Luau Analyzer nesta atualização.
- Não foram executados testes Roblox Studio com 4 ou 8 clientes.
- A geometria, a física das plataformas giratórias, as colisões dos lasers, os sons e os controlos mobile/gamepad exigem validação local.
- DataStore deve ser testado num servidor privado publicado; Studio usa perfis temporários.
- Session locking continua pendente antes de produção.

## Acessibilidade visual e sensorial
- A informação importante não depende apenas da cor: botões têm nomes e instruções textuais; fases, lasers, saídas, checkpoints e meta têm etiquetas de alto contraste.
- As duas saídas do labirinto apresentam o estado por texto (`ABERTA` / `BLOQUEADA`).
- O HUD inclui um menu de acessibilidade com alto contraste, texto maior, movimento reduzido e som ligado/desligado.
- Alto contraste e movimento reduzido estão ativos por omissão.
- O movimento reduzido oculta os efeitos decorativos da onda de choque e evita a animação de desaparecimento gradual das notificações; a mensagem visual e a lógica do jogo mantêm-se.
- Não são usados flashes estroboscópicos, alternâncias rápidas de cor ou tremores de câmara. Os efeitos de jogo não devem piscar.
- As cores são complementares à forma, ao texto e ao estado dos objetos; não são o único meio de identificar perigos ou objetivos.

**Limite:** estas medidas reduzem algumas barreiras e estímulos visuais, mas não garantem ausência de risco para pessoas com epilepsia fotossensível. A experiência ainda exige testes de acessibilidade com jogadores e em vários ecrãs.
