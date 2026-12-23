# Test Plan — MVP 0.4

## Setup
- [ ] Executar `rojo serve default.project.json` na pasta do projeto.
- [ ] Ligar o plugin Rojo no Roblox Studio.
- [ ] Confirmar que os serviços recebem as pastas nos caminhos do `default.project.json`.
- [ ] Abrir View → Output.
- [ ] Em Test → Clients and Servers, selecionar 4 players e iniciar.
- [ ] Repetir com 8 players depois de o teste com 4 passar.
- [ ] Confirmar que o limite de jogadores da experiência está definido como 8 no Creator Dashboard.

## Ciclo
- [ ] Com 1–3 jogadores, o estado fica em espera e não inicia corrida.
- [ ] Com 4 jogadores, o intervalo de 10 segundos começa.
- [ ] Todos os participantes são teletransportados para a plataforma inicial.
- [ ] A contagem decrescente de 3 segundos termina e o cronómetro de 180 segundos inicia.
- [ ] Jogadores que entram durante a corrida ficam no lobby.
- [ ] Ao fim de 180 segundos, aparece o pódio e os prémios são atribuídos.
- [ ] Se todos terminarem antes do tempo, a corrida termina e mostra o pódio.
- [ ] Depois de 10 segundos de resultados, todos regressam ao lobby e a próxima ronda pode iniciar.
- [ ] Um jogador que saia não bloqueia a ronda nem o cleanup.

## Fase 1 — Ponte Falsa
- [ ] Botão lateral é alcançável.
- [ ] A ativação anuncia o nome do jogador e reproduz alerta.
- [ ] Os ladrilhos desaparecem durante 3 segundos.
- [ ] O botão não pode ser reutilizado durante 5 segundos.
- [ ] Quem cai regressa ao checkpoint disponível.

## Fase 2 — Lasers
- [ ] Três lasers movem-se dentro do corredor.
- [ ] Tocar num laser devolve o jogador ao checkpoint.
- [ ] Botão acelera os lasers durante 5 segundos.
- [ ] Cooldown de 8 segundos funciona.
- [ ] Os lasers deixam de afetar jogadores depois do fim da ronda.

## Fase 3 — Plataformas giratórias
- [ ] Todas as plataformas rodam sem se soltarem ou deslocarem da rota.
- [ ] O botão inverte o sentido.
- [ ] Cooldown de 5 segundos funciona.
- [ ] Jogadores conseguem atravessar em PC e mobile sem ficarem presos.

## Fase 4 — Escada e onda de choque
- [ ] Os sete degraus são alcançáveis com salto normal.
- [ ] A ativação anuncia quem usou o botão.
- [ ] Aviso visual e som de alerta duram 1 segundo antes da onda.
- [ ] A onda empurra jogadores próximos, não o ativador.
- [ ] O som de explosão toca.
- [ ] Cooldown de 5 segundos funciona.

## Fase 5 — Labirinto
- [ ] O percurso tem duas saídas inicialmente abertas.
- [ ] O botão fecha uma saída aleatória durante 4 segundos.
- [ ] A saída reabre automaticamente.
- [ ] Cooldown de 8 segundos funciona.

## Fase 6 — Meta
- [ ] Checkpoint intermédio regista o progresso.
- [ ] Cair depois do checkpoint regressa ao ponto correto.
- [ ] Portal regista cada jogador uma única vez.
- [ ] Ordem de chegada é preservada no pódio.

## Loja, leaderstats e áudio
- [ ] Leaderstats mostram `Vitórias` e `Moedas`.
- [ ] Compra de cosmético desconta moedas apenas uma vez.
- [ ] Itens comprados continuam disponíveis na sessão.
- [ ] Rastos, aura, título e emotes funcionam.
- [ ] Emote não é executado durante a corrida.
- [ ] Título aparece no chat moderno; VIP aparece a dourado quando configurado.
- [ ] Alert, Fall, Explosion e Victory reproduzem sons autorizados.
- [ ] Em Studio, perfis são temporários e não aparece erro de DataStore.
- [ ] IDs VIP e Developer Product permanecem a zero enquanto não forem configurados.

## Critérios de aceitação
- [ ] Output do servidor sem erros Lua/Luau.
- [ ] Output dos quatro clientes sem erros.
- [ ] Repetir a ronda pelo menos 3 vezes sem objetos/ligação antigos.
- [ ] Testar saída/entrada e reset de personagem durante a corrida.
- [ ] Testar mobile e gamepad.
- [ ] Validar Luau Analyzer.
- [ ] Validar DataStore em ambiente publicado de teste, não em Studio.
- [ ] Não publicar a experiência enquanto existirem falhas críticas.
