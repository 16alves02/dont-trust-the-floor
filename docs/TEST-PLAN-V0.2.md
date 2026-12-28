# Plano de testes — V0.2

Este plano é para executar no Roblox Studio depois de sincronizar a branch com Rojo. A revisão estática não substitui estes testes.

## Configuração

- Abrir a experiência em ambiente privado de teste.
- Ativar acesso a API Services apenas no ambiente de teste quando forem testados DataStores.
- Usar **Test → Start** com 2, 8 e 16 clientes.
- Manter a janela Output aberta no servidor e nos clientes.
- Confirmar que os RemoteEvents continuam com os nomes `State`, `Notify`, `Data` e `Buy`.

## Ciclo e máquina de estados

- [ ] Servidor inicia em Waiting sem jogadores suficientes.
- [ ] Ao atingir MinPlayers, transita para Intermission.
- [ ] Se um jogador sair durante Intermission e ficar abaixo de MinPlayers, regressa a Waiting.
- [ ] Countdown inicia uma ronda e o identificador Round aumenta exatamente uma vez.
- [ ] Se participantes válidos ficarem abaixo de MinPlayers durante Countdown, a ronda é cancelada e a arena é destruída.
- [ ] Active termina quando resta um ou nenhum jogador, ou quando o tempo chega a zero.
- [ ] Results atribui recompensas uma vez; Cleanup devolve jogadores ao lobby e destrói a arena.
- [ ] Uma exceção simulada num callback não deixa a ronda presa nem mantém a arena ativa.

## Jogadores e respawn

- [ ] Jogador que entra em Countdown/Active/Results fica no lobby e não entra em `alive`.
- [ ] Jogador que sai durante Active é removido de participantes e vivos.
- [ ] Jogador eliminado por plataforma perigosa não volta à arena após respawn.
- [ ] Jogador que usa Reset Character durante Active é eliminado e regressa ao lobby.
- [ ] Jogador que morre durante Countdown não é reinserido quando respawna.
- [ ] Respawn no final da ronda não deixa o jogador preso no vazio.

## Eventos e cleanup

Executar cada evento individualmente e terminar a ronda antes de terminar o respetivo efeito temporário.

- [ ] Chão vermelho: elimina apenas quem está numa plataforma perigosa.
- [ ] Plataformas a cair: elimina ocupantes antes da queda; tarefas pendentes e tweens são cancelados no cleanup.
- [ ] Não te mexas: callback não elimina jogadores depois de Results/Cleanup.
- [ ] Chão tóxico: cores e Danger são restaurados no fim.
- [ ] Piso turbo: WalkSpeed original é restaurado.
- [ ] Só azul é seguro: cores e Danger são restaurados.
- [ ] Gravidade baixa: JumpPower e UseJumpPower originais são restaurados.
- [ ] Meio mapa: plataformas perigosas e quedas não afetam a ronda seguinte.
- [ ] Puxão ao centro: não deixa forças agendadas a atuar após a ronda.
- [ ] Telhas instáveis: posições regressam ao valor inicial e callbacks antigos não movem tiles destruídas.

## Economia e persistência

- [ ] ID inválido, tipo incorreto e ID demasiado longo são rejeitados.
- [ ] Spam de Buy é limitado no servidor.
- [ ] Saldo insuficiente não altera moedas nem inventário.
- [ ] Compra válida desconta saldo uma vez e equipa o cosmético.
- [ ] Invocar duas vezes a atribuição de recompensas para o mesmo token não duplica moedas nem vitórias.
- [ ] Falha de GetAsync bloqueia compras e gravações.
- [ ] Falha de UpdateAsync mantém dirty state para nova tentativa.
- [ ] Alterar moedas enquanto um Save está em curso não perde o dirty state.
- [ ] Testar dois servidores com a mesma conta: esta versão ainda não tem session locking e o teste deve documentar o risco, não ser considerado aprovado.

## HUD e dispositivos

- [ ] Phase, Time, Round e Alive continuam a ser recebidos sem alterar o contrato.
- [ ] Notificações e loja funcionam após respawn.
- [ ] Testar ecrã pequeno, rato/teclado, toque e comando.

## Critério de aprovação

Não retirar o draft nem integrar em `main` até os testes críticos de ciclo, respawn, cleanup e persistência passarem. Registar versão do Studio, número de clientes, passos, resultado e erros da Output.
