# DON'T TRUST YOUR FRIEND — MVP 0.3

## Conceito
Obby competitivo multiplayer para 2–8 jogadores. Todos correm pelo mesmo percurso; ao longo do caminho existem consolas físicas de sabotagem que podem ativar uma onda de choque. O alvo tem aviso prévio e oportunidade de se afastar ou saltar. A sabotagem não elimina diretamente: cria risco e momentos de recuperação.

## Core loop
1. Esperar por pelo menos 2 jogadores.
2. Entrar numa corrida de 100 segundos.
3. Saltar por plataformas ascendentes e alcançar checkpoints.
4. Usar até 2 consolas de sabotagem por jogador.
5. Ser o primeiro a tocar na meta.
6. Receber moedas e regressar ao lobby.

## Regras MVP
- Máximo de 8 participantes por corrida.
- Entradas após o início ficam no lobby e entram na ronda seguinte.
- O servidor é autoritativo: só o servidor decide participantes, progresso, cooldown, cargas, vencedor e recompensas.
- Cada jogador tem 2 cargas de sabotagem por corrida e cooldown de 12 segundos.
- A sabotagem anuncia-se antes de aplicar impulso radial; não elimina diretamente.
- Checkpoints registam progresso de percurso. Cair na lava elimina o participante para a ronda.
- Loja atual é exclusivamente cosmética; sem Game Passes ou Developer Products nesta fase.
- Dados de Studio são temporários e não são guardados.

## Estrutura
- `Config.lua`: regras e catálogo cosmético.
- `Main.server.lua`: orquestração da corrida, autoridade de jogo e remotes.
- `ArenaService.lua`: construção procedural do percurso, consolas, checkpoints e meta.
- `RoundManager.lua`: máquina de estados existente.
- `EventService.lua`: ligações e cleanup de ronda.
- `PlayerLifecycle.lua`: entrada, saída, respawn e teleporte.
- `DataService.lua` / `EconomyService.lua`: perfil e loja cosmética.
- `HUD.client.lua`: interface de corrida e loja.

## Limites conhecidos
- A geometria e distâncias do percurso são um primeiro greybox; precisam de afinação visual e de dificuldade.
- A onda de choque usa velocidade física do servidor; validar comportamento com latência e diferentes avatares.
- A progressão de checkpoints é apresentada como progresso, mas não existe ainda recuperação/respawn no checkpoint.
- Não existem ainda matchmaking por filas, anti-cheat avançado, monetização paga, thumbnails, áudio final ou Analytics.
- Não está validado com Luau Analyzer nem testado com 2–8 jogadores em sessões reais. A integração atual tem de ser testada no Roblox Studio antes de ser considerada jogável.

## Teste imediato no Studio
1. Executar `rojo serve default.project.json` na pasta do projeto.
2. Ligar o plugin Rojo ao servidor.
3. Testar com 2 jogadores.
4. Confirmar que aparece o percurso azul/vermelho/amarelo, com 3 consolas vermelhas.
5. Usar E no PC / botão de interação no comando / prompt no toque para ativar a consola.
6. Verificar que o aviso aparece antes da onda de choque.
7. Tocar nos checkpoints verdes e depois na meta verde.
8. Confirmar que termina a ronda, regressa ao lobby e não aparecem erros no Output.
