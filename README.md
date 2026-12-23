# DON'T TRUST YOUR FRIEND

**Roblox multiplayer obby · Luau · Rojo**

Corre contra 4–8 jogadores numa torre de seis fases. Cada secção tem uma sabotagem que pode virar a corrida. Chega ao portal, sobe ao pódio e ganha moedas para cosméticos. Não confies em ninguém.

## MVP — 6 fases

1. **Ponte Falsa:** botão lateral faz desaparecer as plataformas durante 3 segundos; cooldown de 5 segundos.
2. **Corredor de Lasers:** lasers móveis; botão acelera-os durante 5 segundos; cooldown de 8 segundos.
3. **Plataformas Giratórias:** botão inverte o sentido de rotação; cooldown de 5 segundos.
4. **Escada de Saltos:** onda de choque com aviso visual/sonoro de 1 segundo antes de empurrar jogadores próximos; cooldown de 5 segundos.
5. **Labirinto de Portas:** botão fecha aleatoriamente uma saída durante 4 segundos; cooldown de 8 segundos.
6. **Reta Final:** checkpoint intermédio e portal de vitória.

## Ciclo de jogo
- Espera por pelo menos 4 jogadores.
- Intervalo automático de 10 segundos.
- Teleporte dos participantes para a torre e contagem de 3 segundos.
- Corrida de 180 segundos.
- Pódio, moedas e vitórias.
- Regresso ao lobby e reinício automático.

O servidor aceita até 8 participantes por corrida. Define também o limite máximo de jogadores da experiência como **8** nas configurações do Roblox Creator Dashboard.

## Progressão e cosméticos
- Leaderstats: `Vitórias` e `Moedas`.
- DataStore para guardar moedas, vitórias, itens adquiridos e cosmético equipado em servidores publicados.
- Loja de moedas: rastos, aura, título e emotes.
- Sem vantagens de velocidade, salto ou imunidade na loja.
- VIP cosmético e Developer Product de Pular Fase têm IDs configuráveis, mas começam desativados (`0`). Não são compras ativas no MVP.

## Setup local
1. Abrir PowerShell na raiz do projeto.
2. Executar `rojo serve default.project.json`.
3. No Roblox Studio, abrir uma place Baseplate e ligar o plugin Rojo ao servidor local.
4. Abrir **View → Explorer** e **View → Output**.
5. Ir a **Test → Clients and Servers**, selecionar **4 players** e carregar em **Start**.
6. Aguardar o intervalo de 10 segundos, a contagem decrescente e o teleporte.
7. Testar as seis fases, o pódio, leaderstats e loja.

**Nota sobre dados:** no Roblox Studio os perfis são temporários e não são guardados. O DataStore só persiste em servidores publicados. Não é necessário publicar para testar a mecânica.

## Estrutura
- `src/shared/Config.lua` — regras, preços, IDs opcionais e sons.
- `src/server/Main.server.lua` — ciclo de jogo, autoridade e recompensas.
- `src/server/ArenaService.lua` — torre, seis fases, botões e obstáculos.
- `src/server/RoundManager.lua` — máquina de estados.
- `src/server/EventService.lua` — ligações, tarefas agendadas e limpeza.
- `src/server/PlayerLifecycle.lua` — jogadores, respawn e teleporte.
- `src/server/DataService.lua` — perfis e DataStore.
- `src/server/EconomyService.lua` — moedas, pódio, loja e emotes.
- `src/client/HUD.client.lua` — HUD, sons, loja e títulos no chat.
- `docs/TEST-PLAN-MVP-0.3.md` — validação obrigatória em Studio.

## Estado de validação
Código atualizado na branch de desenvolvimento. **Ainda não certificado como livre de erros nem testado com quatro clientes locais.** A validação no Roblox Studio e o ajuste fino de física/colisões continuam obrigatórios antes de publicar.
