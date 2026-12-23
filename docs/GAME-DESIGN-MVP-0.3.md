# DON'T TRUST YOUR FRIEND — MVP 0.4

## Conceito
Obby competitivo multiplayer para 4–8 jogadores. Uma corrida de três minutos percorre uma torre de seis fases. Cada fase contém um botão de sabotagem acessível a qualquer participante vivo. O objetivo é chegar ao portal antes dos outros, evitando obstáculos e sabotagens.

## Ciclo de partida
1. Lobby aguarda pelo menos 4 jogadores.
2. Intervalo de 10 segundos.
3. Construção da torre e teleporte dos participantes para o início.
4. Contagem decrescente de 3 segundos.
5. Corrida de 180 segundos.
6. Pódio e recompensas.
7. Limpeza da arena, regresso ao lobby e reinício automático.

Máximo de 8 participantes por ronda. Entradas durante uma ronda ficam no lobby para a próxima.

## As seis fases

### 1 — Ponte Falsa
Seis ladrilhos sobre um vazio. Botão lateral faz todos desaparecerem durante 3 segundos. Cooldown: 5 segundos.

### 2 — Corredor de Lasers
Corredor com três lasers móveis. Botão aumenta a velocidade dos lasers durante 5 segundos. Cooldown: 8 segundos. Tocar num laser devolve o jogador ao último checkpoint.

### 3 — Plataformas Giratórias
Plataformas rotativas sobre um percurso. Botão inverte o sentido de rotação. Cooldown: 5 segundos.

### 4 — Escada de Saltos
Sete degraus ascendentes. Botão inicia uma onda de choque: aviso sonoro e visual durante 1 segundo, seguido de impulso radial que empurra jogadores próximos. Cooldown: 5 segundos.

### 5 — Labirinto de Portas
Percurso com duas saídas. Botão escolhe uma saída aleatoriamente e fecha-a durante 4 segundos. Cooldown: 8 segundos.

### 6 — Reta Final
Passadeira final, checkpoint intermédio e portal de vitória.

## Progressão e recompensas
- Leaderstats Roblox: `Vitórias` e `Moedas`.
- Pódio: 1.º lugar +100 moedas e 1 vitória; 2.º +60; 3.º +40.
- Participação: +10 moedas.
- Quem termina fora do pódio recebe mais +20 moedas.
- Loja de moedas com rastos, aura, títulos e emotes.
- Títulos cosméticos apresentados sobre o avatar e no prefixo do chat moderno.
- Emotes só podem ser usados fora da corrida.
- Sem vantagens de movimento ou imunidade compráveis.

## DataStore e compras
- Dados persistentes em servidores publicados; perfil temporário em Studio.
- `VIPGamePassId = 0` e `SkipStageProductId = 0` por omissão.
- VIP está preparado para apenas atribuir tag dourada cosmética.
- Pular Fase está preparado para no máximo uma utilização por ronda, mas permanece desativado até ser definido um ID válido e a decisão de equilíbrio ser aprovada.
- Nenhum produto pago deve ser anunciado enquanto estiver desativado.

## Autoridade e segurança
O servidor controla participantes, estado, cooldowns, botões, checkpoints, chegadas, pódio e moedas. O cliente só apresenta HUD, reproduz sons e envia pedidos de compra/emote. Os pedidos de loja são validados no servidor.

## Limites e validação pendente
- Geometria é greybox; distâncias e física precisam de validação em Studio.
- Colisões dos lasers móveis e transporte sobre plataformas rotativas devem ser testados com 4 e 8 jogadores.
- DataStore não é persistido em Studio; testar persistência em ambiente publicado de teste antes do lançamento.
- Não existe session locking de DataStore; não escalar a economia persistente para produção concorrente sem resolver isso.
- IDs de Game Pass e Developer Product estão a zero.
- Áudio depende de permissões e disponibilidade dos assets configurados.
- Não foi executado Luau Analyzer nem teste multiplayer nesta atualização.

## Teste local
Usar **Test → Clients and Servers → 4 players**. Ver o checklist em `TEST-PLAN-MVP-0.3.md`.

## Acessibilidade visual e sensorial
- A informação importante não depende apenas da cor: botões têm nomes e instruções textuais; fases, lasers, saídas, checkpoints e meta têm etiquetas de alto contraste.
- As duas saídas do labirinto apresentam o estado por texto (`ABERTA` / `BLOQUEADA`).
- O HUD inclui um menu de acessibilidade com alto contraste, texto maior, movimento reduzido e som ligado/desligado.
- Alto contraste e movimento reduzido estão ativos por omissão.
- O movimento reduzido oculta os efeitos decorativos da onda de choque e evita a animação de desaparecimento gradual das notificações; a mensagem visual e a lógica do jogo mantêm-se.
- Não são usados flashes estroboscópicos, alternâncias rápidas de cor ou tremores de câmara. Os efeitos de jogo não devem piscar.
- As cores são complementares à forma, ao texto e ao estado dos objetos; não são o único meio de identificar perigos ou objetivos.

**Limite:** estas medidas reduzem algumas barreiras e estímulos visuais, mas não garantem ausência de risco para pessoas com epilepsia fotossensível. A experiência ainda exige testes de acessibilidade com jogadores e em vários ecrãs.
