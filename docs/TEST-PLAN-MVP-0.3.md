# Validação de multiplayer — DON'T TRUST YOUR FRIEND MVP 0.4

O código ainda precisa de validação local. Assinalar cada ponto apenas depois de o observar no Roblox Studio.

## Preparação
- [ ] Atualizar a cópia local a partir da branch `feat/friend-trap-obby-mvp`.
- [ ] Executar `rojo serve default.project.json`.
- [ ] Ligar o plugin Rojo.
- [ ] Confirmar os caminhos no Explorer.
- [ ] Abrir View → Output.
- [ ] Selecionar 4 jogadores em Test → Clients and Servers.
- [ ] Confirmar que o limite máximo da experiência está configurado como 8.

## Partida
- [ ] Com 1–3 jogadores, fica em espera.
- [ ] Com 4 jogadores, começa o intervalo de 10 segundos.
- [ ] Todos os participantes são teletransportados para o início da torre.
- [ ] A contagem decrescente de 3 segundos é apresentada.
- [ ] A corrida dura até 180 segundos ou termina quando todos chegam/saem.
- [ ] Aparece o pódio, são atribuídas moedas e a ronda reinicia.
- [ ] Jogadores que entram a meio ficam no lobby.

## Seis fases
- [ ] Ponte Falsa: botão lateral, desaparecimento de 3 segundos, cooldown de 5.
- [ ] Lasers: movimento, colisão, aceleração temporária de 5 segundos, cooldown de 8.
- [ ] Plataformas giratórias: movimento, inversão de sentido, cooldown de 5.
- [ ] Escada: todos os saltos são alcançáveis; aviso visual/sonoro de 1 segundo; impulso; cooldown de 5.
- [ ] Labirinto: duas saídas abertas por omissão; uma fecha durante 4 segundos; cooldown de 8.
- [ ] Reta final: checkpoint intermédio e portal de vitória.

## Economia e interface
- [ ] Leaderstats `Vitórias` e `Moedas`.
- [ ] Loja compra e equipa cada item uma única vez.
- [ ] Rastos, aura, título e emotes.
- [ ] Prefixo de título no chat moderno.
- [ ] VIP permanece desativado enquanto o ID for 0.
- [ ] Developer Product permanece desativado enquanto o ID for 0.
- [ ] Sons Alert, Fall, Explosion e Victory carregam sem erros de asset.

## Robustez
- [ ] Testar reset de personagem em cada fase.
- [ ] Testar saída de jogador durante a ronda.
- [ ] Repetir pelo menos três rondas seguidas.
- [ ] Testar com 8 jogadores.
- [ ] Testar mobile e gamepad.
- [ ] Output do servidor sem erros Lua/Luau.
- [ ] Output dos quatro clientes sem erros.
- [ ] Executar Luau Analyzer.

## Persistência e lançamento
- [ ] Confirmar que o perfil é temporário no Studio.
- [ ] Testar DataStore em servidor de teste publicado, com API Services ativado e experiência privada.
- [ ] Implementar session locking antes de escalar DataStore para produção.
- [ ] Não publicar enquanto existirem falhas críticas.

## Acessibilidade e conforto visual
- [ ] Completar a corrida sem depender de distinguir vermelho/verde.
- [ ] Identificar todos os botões através do nome e da ação apresentados.
- [ ] Identificar lasers pela sinalização textual e forma, mesmo em escala de cinzentos.
- [ ] Distinguir as saídas A/B pelo texto ABERTA/BLOQUEADA.
- [ ] Localizar CHECKPOINT e META pelas etiquetas, sem usar a cor.
- [ ] Ativar/desativar Alto Contraste e confirmar contornos e texto legíveis.
- [ ] Ativar Texto Maior e confirmar que os elementos não ficam cortados.
- [ ] Ativar Movimento Reduzido e confirmar que os VFX decorativos da onda ficam ocultos e as notificações permanecem legíveis.
- [ ] Desligar Efeitos Sonoros e confirmar que todas as instruções continuam visíveis.
- [ ] Testar com filtros do Windows para deuteranopia, protanopia e tritanopia, sem depender deles para compreender o jogo.
- [ ] Testar em escala de cinzentos e com brilho de ecrã reduzido.
- [ ] Confirmar que não existem flashes estroboscópicos, piscar repetitivo ou tremores de câmara.
- [ ] Validar em PC, mobile e gamepad.
