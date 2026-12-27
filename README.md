# STDEV Interactions
**Versão:** 1.0.0 • RedM / RSG Core / VORP Core via STDEV Core • GPL-3.0

Interações com móveis e locais existentes no mundo, diretamente pelo **ALT (ox_target)**. Não utiliza painel próprio, NUI, vorp_menu, menus de RSG, inventário, itens ou banco de dados.

## Instalação

1. Pare o servidor e faça backup do recurso anterior. Remova ou desative `spooni_interactions` para evitar duas opções e animações concorrentes.
2. Extraia a pasta `stdev-interactions` para a pasta de resources (não renomeie).
3. Mantenha o framework e as dependências normais da sua base. Use o [STDEV Core](https://github.com/AndySantie/stdev-core) (distribuído separadamente), versão **1.1.0-beta.13** ou versão 1.x compatível posterior, OneSync e uma versão do ox_target para RedM que implemente `addModel`, `removeModel`, `addSphereZone`, `removeZone`; a navegação utiliza categorias locais, sem depender de openMenu/menuName.
4. Configure a ordem no server.cfg.

### RSG
```cfg
# Dependências da base já existentes:
ensure oxmysql
ensure ox_lib
ensure rsg-core
ensure rsg-inventory
ensure stdev-core
ensure ox_target
ensure stdev-interactions
```

### VORP
```cfg
# Dependências da base já existentes:
ensure oxmysql
ensure ox_lib
ensure vorp_core
ensure vorp_inventory
ensure stdev-core
ensure ox_target
ensure stdev-interactions
```

Não execute RSG e VORP simultaneamente em detecção automática. O STDEV Core centraliza o framework, a identificação do personagem, notificações e callbacks. Interações não movimentam itens, dinheiro, XP, saúde ou necessidade de jogador; banho limpa sujeira visual.

## Como usar

- Aproxime-se de uma cadeira, banco, sofá, cama, colchão, banheira, piano ou outro prop compatível.
- Segure **ALT**, aponte para o objeto e escolha diretamente a ação no próprio ox_target. Em bancos e camas com vários lugares, escolha a variante identificada como esquerda, direita, centro, superior ou inferior.
- Sentar, Descansar, Tocar piano e Tomar banho são ações diretas. Instrumentos e Beber e fumar agrupam as ações compatíveis; escolha a categoria e, caso o target feche, abra o ALT novamente sobre o mesmo objeto. Voltar retorna à lista inicial. Nenhum painel adicional.
- Para mudar a ação no mesmo lugar, abra novamente o ALT e selecione a categoria e uma ação válida para o seu assento.
- Ao selecionar uma ação, o personagem é posicionado no local e direção exatos do perfil, como no código original. A entrada animada é solicitada no próprio lugar, sem busca de caminho. Se o cenário não iniciar em aproximadamente 800 ms ou não concluir a entrada já iniciada em 2,4 s, o método original é executado uma única vez, desde que o objeto e a posição continuem válidos. Nem todo cenário possui uma animação de entrada; nesses casos, o posicionamento direto é preservado.
- Após confirmar o primeiro cenário sentado, a câmera nativa faz uma transição suave de 1,5 segundo da visão atual para a vista frontal levemente lateral e próxima ao nível dos olhos. Mover manualmente a câmera interrompe essa transição; trocar de ação ou levantar não força nova câmera. A distância/zoom, colisões e perspectiva continuam sob controle do RedM.
- Mantenha **Backspace** pressionado para sair ou cancelar a entrada; o comando `/levantar` é uma alternativa.
- Não é possível iniciar montado, dentro de veículo, morto, em combate, caindo, nadando ou em áreas bloqueadas.
- Os lugares são reservados temporariamente pelo servidor e liberados ao sair, desconectar, mudar de personagem, perder o prop ou expirar.
- Objetos estáticos e mapas personalizados não são criados por este recurso. Eles precisam existir no mundo/mapa. Os mapas da igreja ou outros complementos podem ser necessários para determinados identificadores legados.

### Estrutura esperada no ALT (exemplo; não é uma captura do RedM)

```text
ALT → Cadeira
    Sentar
    Instrumentos
    Beber e fumar

ALT → Instrumentos (mesma cadeira)
    Tocar violão
    Tocar banjo
    Tocar gaita
    ...
    Voltar

ALT → Banco com múltiplos lugares
    Sentar — Esquerda
    Sentar — Direita
    Instrumentos
    Beber e fumar
```

## Configuração

- `shared/settings.lua`: idioma padrão pt-br, retorno ao levantar, props extras, áreas bloqueadas.
- `Config.ShowExtraActions = false`: esconde ações secundárias desnecessárias (artesanato, leitura e similares). As ações de sentar alternativas são selecionadas internamente. `Config.CategoryTimeoutMs`: tempo para reabrir a categoria local (20 s por padrão).
- `Config.DevMode = false`: diagnóstico desligado por padrão. Para suporte, ative temporariamente e reinicie o recurso; `/interacoesdiag` mostra no F8 a última etapa da seleção, reserva, animação ou falha.
- `Config.SmoothScenarioEntry = true`: posicionamento original e cenário com animação de entrada no lugar. Com `false`, reproduz imediatamente o método original. `Config.ScenarioEntryStartTimeoutMs = 800` e `Config.ScenarioEntryActiveTimeoutMs = 2400` controlam apenas a confirmação da entrada; não há busca de caminho até o assento. Animações com dicionário próprio (banho/dança), troca de ação no mesmo lugar e saída são independentes dessa configuração.
- `Config.SeatCamera.Enabled = true`: autoenquadramento opcional apenas em ações sentadas (cadeiras, bancos, sofás e instrumentos de assento). `Heading = 165.0` e `Pitch = -4.0` são ângulos iniciais frente/lateral e altura de visão; padrão do recurso. `TransitionMs = 1500` controla a duração da transição em milissegundos (0 = instantânea, máximo 3000); ajuste em `shared/settings.lua` se desejar. Primeira pessoa, mira, pausa e câmeras de outros recursos são respeitadas. Com `Enabled = false`, a câmera não é ajustada pelo recurso.
- `Config.TeleportBackOnStop`: comportamento original de retornar ao ponto inicial ao levantar voluntariamente, com limites e verificações; interrupções não teleportam.
- `Config.ExperimentalProps`: ativa os perfis adicionais (padrão true). Os novos nomes foram conferidos em catálogos, mas os offsets precisam de validação em jogo. A correção do alias nativo de cadeira e a posição inferior da beliche permanecem mesmo com os extras desabilitados.
- `shared/interactions.lua`: perfis base, coordenadas de banho e props customizados.
- `shared/extra_props.lua`: perfis dos props novos. Use x/y/z relativos, raio, heading e rótulo do lugar. Não confunda origem do prop com o assento.
- `shared/common.lua`: cenários/animações e listas.
- `server/config.lua`: parâmetros de segurança, expiração e tolerância das reservas — disponibilizado somente ao servidor.
- `docs/CATALOGO.md`: todos os identificadores registrados e fontes.

A reinicialização do recurso é necessária após editar a configuração compartilhada. Se o Core ou framework for reiniciado, reinicie os produtos dependentes conforme documentação do Core.

## Registro de itens / SQL
Não aplicável. Nenhuma tabela, imagem de inventário, item ou cadastro de job é necessário.

## Créditos e licença

Adaptação STDEV Development, com base em **Spooni Development — spooni_interactions**, arquivo fornecido pelo usuário, revisão de origem `07eb32aa573a6ac5dcfb25ab7189b4c92be079de`. Preservada a licença GPL-3.0 e os créditos (consulte LICENSE e NOTICE.md). Não há redistribuição de modelos do jogo: somente nomes, offsets e chamadas de API.

## Segurança e limitações
- As reservas são cosméticas, temporárias e vinculadas ao jogador, ped, bucket e geometria do lugar. O servidor valida ações/modelos cadastrados, distância, entidades em rede e áreas bloqueadas.
- O servidor não consegue comprovar a existência de todos os props estáticos do mapa. Por padrão eles são aceitos mediante whitelist e proximidade, sem qualquer vantagem econômica. Para restringir a objetos em rede e locais fixos, configure `ServerConfig.AllowStaticMapObjects = false`.
- Os 310 nomes de modelos e 9 pontos de banho são o catálogo cadastrado, não uma garantia de alinhamento em todos os mapas ou modelos. Os perfis extras são configuráveis.

## Validação
A versão 1.0.0 preserva a entrada animada, o menu contextual e a transição de câmera de 1,5 segundo. Foram aprovadas 422 verificações simuladas e a sintaxe Lua foi validada. As APIs RSG/VORP são centralizadas no STDEV Core; é necessário confirmar o comportamento visual e a integração na versão do servidor em uso. Consulte [AUDITORIA.md](AUDITORIA.md) e [TESTE.md](TESTE.md).

---

**STDEV Development**
