# DON'T TRUST THE FLOOR

Jogo Roblox multiplayer de sobrevivência caótica, escrito em Luau e organizado com [Rojo](https://rojo.space/).

## Estado atual

**V0.2 — fundação em desenvolvimento.** A base inclui lobby, arena procedural 7×7, dez eventos, loja cosmética e HUD. A arquitetura de servidor está a ser separada em serviços e ainda precisa de validação no Roblox Studio.

## Estrutura

- `src/shared/Config.lua`: configuração e catálogo.
- `src/server/Main.server.lua`: orquestração do jogo e ciclo de vida dos jogadores.
- `src/server/RoundManager.lua`: máquina de estados e identificador de ronda.
- `src/server/EventService.lua`: tarefas, ligações e efeitos temporários com cleanup por ronda.
- `src/server/EconomyService.lua`: rate-limit de compras e recompensas idempotentes.
- `src/server/PlayerLifecycle.lua`: entrada/saída, CharacterAdded, respawn e teleporte seguro.
- `src/server/DataService.lua`: perfis, sanitização e persistência.
- `src/server/ArenaService.lua`: geração, estado e destruição da arena.
- `src/client/HUD.client.lua`: interface.
- `docs/ARCHITECTURE-V0.2.md`: estados, contratos internos e invariantes.
- `docs/TEST-PLAN-V0.2.md`: plano de validação manual no Roblox Studio.
- `default.project.json`: mapeamento Rojo.

## Fundação V0.2

O ciclo de ronda usa os estados `Waiting → Intermission → Countdown → Active → Results → Cleanup`. O servidor congela os participantes no início da ronda; entradas a meio ficam como espectadores e um respawn não reinscreve um jogador. Callbacks de eventos usam o token da ronda e são invalidados no cleanup. As propriedades temporárias dos Humanoids são restauradas e as ligações `Touched` são desligadas.

Os nomes e payloads dos RemoteEvents existentes mantêm-se: `State`, `Notify`, `Data` e `Buy`.

## Segurança e persistência

O cliente não define saldo, preço, vitória ou eliminação. O servidor valida o item, saldo e frequência de compras. O DataStore usa `UpdateAsync`, retries limitados, sanitização por catálogo e bloqueia gravações quando o carregamento falha. A versão dirty impede que uma gravação bem-sucedida apague alterações locais feitas enquanto o pedido estava em curso. Se um jogador sair após falhas de gravação, o snapshot fica em memória para novas tentativas e é recuperado antes de carregar uma nova sessão no mesmo servidor.

**Limitação importante:** `UpdateAsync` não substitui session locking. Duas sessões simultâneas do mesmo utilizador ainda podem sobrescrever progresso. A recuperação de gravações após saída do jogador também necessita de testes e estratégia de produção. Não lançar com tráfego significativo antes de implementar locking e recuperação de sessão.

## Instalação e testes

1. Instala Roblox Studio e Rojo (plugin e CLI).
2. Clona este repositório e executa `rojo serve` na raiz.
3. Liga o plugin Rojo no Studio e sincroniza `default.project.json`.
4. Publica como experiência privada para testes.
5. Ativa **Enable Studio Access to API Services** apenas num ambiente de teste.
6. Testa em **Test → Start** com pelo menos dois jogadores.

### Checklist antes de integrar/publicar

- [ ] Validar sintaxe e tipos Luau no Roblox Studio.
- [ ] Testar 2, 8 e 16 jogadores.
- [ ] Testar entrada/saída durante Intermission, Countdown e Active.
- [ ] Testar morte, reset e respawn durante uma ronda.
- [ ] Forçar fim de ronda durante cada evento e confirmar cleanup.
- [ ] Confirmar restauro de WalkSpeed, JumpPower, cores e plataformas.
- [ ] Testar compras inválidas, repetidas e saldo insuficiente.
- [ ] Testar falhas de DataStore, gravações concorrentes e reentrada.
- [ ] Testar mobile, PC e comando.

O código ainda não foi executado no motor Roblox nesta fase. Não está declarado pronto para produção e o PR deve permanecer em draft até à validação no Studio.
