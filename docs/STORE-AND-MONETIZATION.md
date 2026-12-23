# Página do jogo e monetização — DON'T TRUST YOUR FRIEND

## Identidade
- Nome: DON'T TRUST YOUR FRIEND
- Género: Competitive Multiplayer Obby / Party
- Promessa: atravessa seis fases, ativa sabotagens e chega primeiro ao portal.
- Tagline: *Trust no one. Reach the finish.*
- Público: partidas rápidas com 4–8 jogadores.

## Descrição provisória
```text
DON'T TRUST YOUR FRIEND

Seis fases. Quatro a oito jogadores. Só um chega primeiro!

Corre pela ponte falsa, escapa aos lasers, atravessa plataformas giratórias e sobrevive às sabotagens dos teus amigos. Fecha uma saída, acelera os lasers ou manda uma onda de choque. Depois, corre para o portal antes que o tempo acabe.

🏁 Corridas competitivas de 3 minutos.
💥 Seis fases com botões de sabotagem.
🚩 Checkpoint na reta final.
🏆 Pódio, vitórias e moedas.
🎨 Desbloqueia rastos, títulos e emotes.

Confias nos teus amigos? Má ideia.
```

A descrição só deve ser publicada depois de validar a experiência completa e os controlos em PC, mobile e gamepad.

## Direção do ícone 512 × 512
Dois avatares blocky originais numa ponte suspensa. Um carrega num botão vermelho luminoso; o outro perde o equilíbrio enquanto um ladrilho desaparece. Fundo azul-céu, vermelho e amarelo em contraste. Enquadramento aproximado, silhuetas fortes, expressões legíveis em miniatura. Sem texto, logótipos ou marcas de terceiros.

### Prompt
```text
Square 1:1 Roblox-inspired 3D game icon, two original blocky toy-like avatars on a colorful floating obstacle bridge high above soft clouds. In the foreground, a mischievous avatar presses a large glowing red sabotage button with a cheeky grin. Behind them, a surprised rival avatar slips as one bridge tile disappears. Bright sky-blue background, vivid red and warm yellow accents, glossy plastic materials, expressive readable faces, strong silhouette, close dynamic composition, crisp studio lighting, polished family-friendly multiplayer game artwork, designed to remain readable at 512x512 and as a tiny mobile thumbnail. No words, no logos, no watermark, no clutter.
```

## Loja de moedas — implementada no código
- Rasto Azul — 150 moedas.
- Rasto Rosa — 250 moedas.
- Aura Dourada — 500 moedas.
- Título PRO — 350 moedas.
- Riso Troll — 180 moedas.
- Aceno Provocador — 220 moedas.

Os itens são cosméticos. Não dão velocidade, salto, imunidade ou vantagem de percurso.

## Compras opcionais — preparadas, desativadas
- **VIPGamePassId = 0:** slot de configuração e verificação de posse. O VIP apenas atribui etiqueta dourada; não altera a jogabilidade.
- **SkipStageProductId = 0:** slot de configuração, pedido de compra e tratamento de recibo com limite de uma utilização por ronda. Está desativado por omissão.

A compra Pular Fase cria uma vantagem competitiva e entra em tensão com o princípio de não pay-to-win. Não configurar nem ativar sem decidir primeiro se o produto deve ser removido ou se a corrida deixa de contar para o pódio de quem o usa.

## Monetização não ativada
Não existem IDs reais de produtos configurados, compras pagas ativas, preços em Robux definidos ou validação de recibos em ambiente de produção. Não anunciar estes produtos como disponíveis.
