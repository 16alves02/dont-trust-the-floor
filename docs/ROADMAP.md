# Roadmap — DON'T TRUST YOUR FRIEND

## MVP 0.4 — torre competitiva
- [x] Projeto Rojo e estrutura modular Luau.
- [x] Lobby com mínimo de 4 e máximo de 8 participantes por corrida.
- [x] Intervalo de 10 segundos, teleporte, contagem decrescente e corrida de 180 segundos.
- [x] Seis fases: ponte falsa, lasers móveis, plataformas giratórias, escada/onda de choque, labirinto e reta final.
- [x] Botões de sabotagem com cooldowns e avisos.
- [x] Checkpoint intermédio, portal de vitória, pódio e recompensas.
- [x] Leaderstats de Vitórias e Moedas.
- [x] Loja de cosméticos, rastos, aura, títulos e emotes.
- [x] HUD, notificações e integração de sons configurados.
- [x] Perfis temporários em Studio e DataStore em servidores publicados.
- [ ] Luau Analyzer e validação de sintaxe/tipos.
- [ ] Teste completo com 4 jogadores locais.
- [ ] Teste com 8 jogadores e validação de mobile/gamepad.
- [ ] Verificar permissões e carregamento dos assets de áudio.
- [ ] Testar DataStore em servidor privado publicado.
- [ ] Implementar session locking antes de produção.

## 0.5 — polimento e retenção
- [ ] Afinar geometria, dificuldade e física das seis fases com base nos testes.
- [ ] Melhorar animações, VFX, feedback de checkpoints e pódio.
- [ ] Tutorial curto e onboarding para novos jogadores.
- [ ] Leaderboard global com OrderedDataStore.
- [ ] Mais variações de obstáculos sem aumentar a complexidade do core loop.
- [ ] Telemetria de retenção e balanceamento.

## 1.0 — lançamento
- [ ] Testes de carga, mobile e consola.
- [ ] DataStore com session locking, reconciliação e recuperação.
- [ ] Política final de monetização sem vantagens competitivas pagas.
- [ ] IDs e recibos de produtos pagos revistos e testados, se forem aprovados.
- [ ] Ícone, thumbnails, descrição e página da experiência.
- [ ] Revisão de acessibilidade, segurança e moderação.
- [ ] Publicação apenas após aprovação explícita.

## Acessibilidade contínua
- [x] Etiquetas de texto em botões, lasers, saídas, checkpoints e meta.
- [x] Opções de alto contraste, texto maior, movimento reduzido e som.
- [x] Movimento reduzido oculta VFX decorativos da onda de choque.
- [ ] Testes com pessoas com diferentes tipos de daltonismo e sensibilidade visual.
- [ ] Validar legibilidade em ecrãs pequenos, escala de cinzentos e brilho baixo.
- [ ] Rever todos os efeitos novos para excluir flashes e padrões repetitivos.
