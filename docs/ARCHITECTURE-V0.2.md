# V0.2 — Arquitetura do servidor

## Objetivo

Substituir o booleano global de ronda e tarefas temporárias soltas por um ciclo de vida explícito, com autoridade do servidor, invalidação de callbacks e cleanup determinístico. Esta fase não acrescenta eventos nem altera o contrato público do HUD.

## Máquina de estados

Transições permitidas:

`Waiting → Intermission → Countdown → Active → Results → Cleanup → Waiting`

Transições de recuperação:
- `Intermission → Waiting` se deixar de haver jogadores suficientes.
- `Countdown → Cleanup` se a ronda perder todos os participantes antes de começar.
- Qualquer falha durante uma ronda deve conduzir a `Cleanup`, nunca deixar a arena ou os efeitos ativos.

O `RoundManager` é a única fonte de verdade para o estado e para o identificador monotónico da ronda. Cada ronda recebe um token. Callbacks assíncronos só podem executar se o token continuar atual e o estado continuar `Active`.

## Responsabilidades e APIs

### Main.server.lua — orquestração
- Cria remotes com os mesmos nomes: `State`, `Notify`, `Data`, `Buy`.
- Coordena serviços e mantém o payload de estado compatível com o HUD.
- Não mantém um segundo booleano `roundActive`.

### RoundManager
- `Transition(nextState, time, extra)`: valida transições.
- `BeginRound()`: incrementa e devolve o token.
- `IsCurrent(token)`, `IsActive()`, `GetState()`.
- Estados: Waiting, Intermission, Countdown, Active, Results, Cleanup.

### EventService
- `Begin(token)`: inicia o âmbito de efeitos da ronda.
- `Delay(seconds, callback)`: callback condicionado ao token e ao estado Active.
- `TrackConnection(connection)`: regista ligações de duração limitada à ronda.
- `SetHumanoidProperty(humanoid, property, value)`: guarda o valor original uma vez e restaura-o no cleanup.
- `Cleanup()`: invalida primeiro o token, cancela tarefas rastreadas, desliga ligações e restaura propriedades.

### ArenaService
- Continua responsável pela criação, estado e destruição das plataformas.
- A destruição da arena cancela quedas/tweens pendentes e é o limite final de vida das plataformas de uma ronda.

### PlayerLifecycle
- O módulo gere ligações CharacterAdded, carregamento de perfil, respawn e teleporte validado; Main fornece os callbacks de estado.
- A lista de participantes é congelada no início da ronda.
- Entradas durante Countdown/Active/Results são espectadores e ficam no lobby.
- Uma morte ou reset remove o jogador da lista de vivos; um respawn nunca o reinscreve.
- Saídas removem imediatamente referências de participantes, vivos e rate-limit.
- Teleportes usam `Character:PivotTo` apenas depois de validar personagem e HumanoidRootPart.

### Economy / Shop
- Compras validadas no servidor, com debounce por jogador.
- Recompensas atribuídas a partir de um snapshot de sobreviventes e uma chave (round token, UserId), no máximo uma vez.
- O cliente nunca determina preço, saldo ou recompensa.

### DataService
- `UpdateAsync` e retries limitados já existem na base anterior.
- V0.2 protege alterações concorrentes durante uma gravação local com versão de dirty state e mantém snapshots pendentes em memória para retry/reentrada no mesmo servidor.
- O callback UpdateAsync não é session locking. Duas sessões simultâneas continuam a exigir um mecanismo de lock antes de produção.

## Invariantes

1. Só `RoundManager` altera o estado da ronda.
2. Só jogadores marcados como vivos e participantes podem ser eliminados ou receber recompensa.
3. Um callback de evento não atua depois de o token ser invalidado.
4. Cada efeito temporário regista o seu restauro antes de alterar propriedades.
5. Cada participante recebe no máximo uma recompensa por ronda.
6. Falha de carregamento de perfil bloqueia gravações desse perfil.
7. Nenhum jogador que entre ou faça respawn a meio da ronda passa a participante.

## Compatibilidade

O HUD continua a receber:
- `State`: `{Phase, Time, Round, Players, Alive, Extra}`
- `Notify`: mensagem textual
- `Data`: `{Coins, Wins, Owned, Equipped, Shop}`
- `Buy`: ID do item

Os nomes e os payloads acima não devem mudar nesta fase.

## Limites de validação

A revisão estática e a consistência dos contratos não substituem Roblox Studio. Testes com servidor local e 2/8/16 jogadores, respawn, saída durante evento, DataStore e dispositivos continuam obrigatórios antes de retirar o draft ou integrar em main.
