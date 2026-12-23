# DON'T TRUST THE FLOOR

Jogo Roblox multiplayer de sobrevivência caótica. Projeto organizado com [Rojo](https://rojo.space/) e Luau.

## v0.2
- Lobby e arena procedural 7×7.
- Ciclo de rondas automático com intervalo, contagem, sobrevivência e resultados.
- 10 eventos aleatórios.
- Eliminação validada no servidor quando um jogador toca numa plataforma perigosa.
- Moedas, vitórias, loja de cosméticos e efeitos visuais.
- DataStore com UpdateAsync, sanitização e tentativas.
- Rate limit básico e validação de compras no servidor.
- HUD para diferentes tamanhos de ecrã.

## Instalação
1. Instala Roblox Studio e Rojo (plugin e CLI).
2. Clona este repositório e executa `rojo serve` na raiz.
3. Liga o plugin Rojo no Studio e sincroniza `default.project.json`.
4. Publica como experiência privada para testes.
5. Ativa **Enable Studio Access to API Services** apenas para testar DataStore.
6. Testa em **Test → Start** com pelo menos dois jogadores.

## Estrutura
- `src/shared/Config.lua`: configuração e catálogo.
- `src/server/`: dados, arena, eventos, rondas, cosméticos e arranque.
- `src/client/HUD.client.lua`: interface.

## Segurança
O cliente não define saldo, preço, vitória ou eliminação. O servidor valida item, saldo e frequência de compras. Os dados são sanitizados e guardados com UpdateAsync e retries.

**Limitação de produção:** ainda não existe session locking distribuído. Antes de uma experiência com tráfego significativo, adicionar bloqueio de sessão e reconciliação de sessões.

## Checklist antes de publicar
- [ ] Testar 2, 8 e 16 jogadores.
- [ ] Testar entradas/saídas durante todas as fases.
- [ ] Testar morte, reset e respawn durante uma ronda.
- [ ] Verificar restauração de velocidade, salto e plataformas após eventos.
- [ ] Testar compras inválidas/repetidas e saldo insuficiente.
- [ ] Testar persistência entre sessões e falhas do DataStore.
- [ ] Testar mobile, PC e comando.

O código ainda necessita de validação no motor Roblox; não está declarado pronto para produção.