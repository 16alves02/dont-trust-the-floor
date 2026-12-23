# DON'T TRUST YOUR FRIEND

**Roblox multiplayer obby · Luau · Rojo**

Corre contra os teus amigos, salta por um percurso suspenso e usa as consolas de sabotagem para os fazer perder o ritmo. Só há uma regra: não confies em quem está ao teu lado.

## MVP 0.3
- Corridas para 2–8 jogadores.
- Percurso ascendente com saltos, checkpoints e meta.
- Três consolas de sabotagem no percurso.
- Duas cargas de sabotagem por jogador e cooldown.
- Onda de choque com aviso prévio; empurra adversários, mas não elimina diretamente.
- Recompensas e loja cosmética.
- HUD adaptado a ecrãs pequenos.

## Estado
Em desenvolvimento. Esta branch substitui o antigo protótipo de sobrevivência por um obby competitivo. A implementação ainda precisa de testes no Roblox Studio e validação de Luau; não está pronta para publicação.

## Setup
1. Instalar Roblox Studio, Rojo CLI e plugin Rojo.
2. Executar `rojo serve default.project.json` na raiz.
3. Ligar o plugin Rojo no Studio.
4. Em **Test → Clients and Servers**, iniciar com 2 jogadores.
5. Aguardar o intervalo e a contagem decrescente.

No Studio, os perfis são temporários e não são persistidos. Não é necessário publicar a experiência para testar a mecânica.

## Estrutura
- `src/shared/Config.lua` — regras e catálogo.
- `src/server/Main.server.lua` — ciclo de jogo e autoridade do servidor.
- `src/server/ArenaService.lua` — percurso, checkpoints, consolas e meta.
- `src/server/PlayerLifecycle.lua` — jogadores e respawn.
- `src/server/DataService.lua` — perfis.
- `src/server/EconomyService.lua` — moedas e cosméticos.
- `src/client/HUD.client.lua` — interface.
- `docs/GAME-DESIGN-MVP-0.3.md` — regras, loop e plano de teste.

## Próximas fases
1. Validar o loop com 2–8 jogadores.
2. Afinar distâncias, checkpoints e força das armadilhas.
3. Melhorar feedback visual/sonoro e animações.
4. Adicionar mais percursos e variações.
5. Avaliar monetização cosmética depois de provar retenção.
