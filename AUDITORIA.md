# Auditoria — STDEV Interactions 1.0.0

## Referências atuais

| Recurso | Revisão consultada |
|---|---|
| stdev-core | 76252a8e4a75b024a1fe6f442d3b16b99ba7218e |
| stdev-mining | fe8e9806fe7459d378b094dca1a729c3c5759655 |
| stdev-skinner | 870a98691c3b6f99a0b918b8bbacdfecd63617a6 |
| stdev-farming | 2be4a0a8dd3d0fa73dff9bca1c794ec04a51c994 |

Últimos commits conferidos no GitHub em 27/12/2026. O PADRAO-STDEV.md do Farming e a documentação pública da API do Core foram consultados. A distribuição do Core é separada; o repositório consultado contém a documentação pública, não sua implementação completa. Esta auditoria não revalida internamente o Core ou o target.

## Escopo e arquitetura

- Recurso exclusivamente de interações imersivas, sem itens, dinheiro, XP, empregos, pagamentos, banco ou NUI próprios. Nenhuma pasta de instalação SQL/imagens de inventário é necessária.
- Integração com RSG e VORP exclusivamente pelos exports e eventos documentados do STDEV Core 1.1.0-beta.13. OneSync e ox_target compatível com RedM são dependências explícitas.
- Configurações gerais, perfis, modelos e traduções no compartilhado; validações de reserva e seus limites exclusivamente no servidor.
- Catálogo de 310 nomes (224 originais + 86 adicionais), 9 locais fixos e 44 grupos de modelos simulados. Os modelos extras dependem da presença no mapa e da validação dos offsets em jogo.
- Preservados a licença GPL-3.0 original, os créditos e o código-fonte correspondente.

## Revisão e correções da distribuição pública

| Área | Resultado |
|---|---|
| Versão | Manifesto e documentação 1.0.0; rastreio e comando de diagnóstico desligados por padrão. |
| Menus | Menu ALT contextual, categorias locais e três formatos de callback preservados; nenhum painel separado. |
| Entrada e câmera | Posições, cenários, alternativas de compatibilidade e parâmetros da câmera anterior preservados. |
| Geometria de rede | Resolver entidade, tipo, modelo, bucket, coordenadas e orientação do servidor; negar geometria não finita ou falha ao consultar native. Invalidar reserva após deslocamento ou rotação acima de 20 graus. |
| Áreas bloqueadas | Validar posição do jogador, origem do objeto e destino da ação no servidor. |
| Retorno do callback | Verificar valores numéricos finitos no cliente antes de usar posição da reserva, liberar a reserva caso o retorno seja inválido. |
| Limpeza | Proteger carregamento/remoção de dicionários e liberação da reserva, inclusive se houver falha na limpeza do ped. |
| Desempenho | Reutilizar texto do prompt; evitar consulta duplicada de estado de rede; remover variável não utilizada. |
| Segurança de distribuição | Removidos relatos de desenvolvimento e histórico desnecessário da documentação pública, sem credenciais, webhooks, chamadas HTTP ou conteúdo externo executável. |

## Reservas, concorrência e limites

- Uma reserva por jogador, recusa do mesmo lugar no mesmo bucket e liberação associada ao source/token. Prazo de 20 s, renovação a cada 5 s, cooldown de solicitação de 650 ms e limites de callback também fornecidos pelo Core conforme sua documentação.
- NetID em rede é resolvido no servidor; para objetos estáticos sem NetID, a autenticidade do modelo enviado não é comprovável pelo servidor. A whitelist, os limites de proximidade e o caráter cosmético minimizam o impacto, mas não substituem uma política anticheat. Para ambientes que exigem confirmação de entidade, desative `AllowStaticMapObjects`.
- Ped sincronizado, jogador conectado, proximidade, bucket e ID de personagem quando disponível. A verificação de morte e restrições de cenário é local; não usar saúde reportada pelo servidor como requisito de ação cosmética.
- Liberação ao sair, expirar, desconectar, perder objeto ou trocar contexto. Reservas são temporárias, sem persistência; reiniciar o recurso/Core exige uma nova interação.
- Não há pagamentos, itens, movimentação de outro jogador, evolução, status ou SQL. Não há superfícies de duplicação econômica próprias a este recurso.
- Nenhuma garantia de segurança absoluta contra um cliente modificado ou terceiros; o ambiente, Core, OneSync e dependências devem estar atualizados.

## Animação e câmera

- Alinhamento pela posição e rotação do perfil, seguido de TASK_START_SCENARIO_IN_PLACE_HASH com entrada habilitada. Sem busca de caminho. Alternativa direta só uma vez após falha/timeout e revalidação.
- Câmera nativa somente após confirmar a primeira ação sentada; interpola os ângulos atuais até Heading=165.0 e Pitch=-4.0 por 1500 ms, configurável. Arco curto, curva smoothstep e cancelamento por controle manual ou término/troca de sessão. Sem câmera de script, alterações de zoom ou bloqueio de controles.
- Fontes técnicas: https://noloxoyt.github.io/RRDR2/n/task/TASK_START_SCENARIO_IN_PLACE_HASH.html, https://docs.redm.store/redm-native-reference/natives/cam/cam-natives-2 e https://github.com/Nowimps8/RedM-info/blob/master/Controls.cs. A lista de modelos e fontes está em docs/CATALOGO.md.

## Desempenho

Registro agrupado no target, sem scanner global de entidades, sem SQL e sem loop contínuo de câmera. O prompt de saída é processado por frame apenas durante a interação. O controlador verifica estados de 100 a 500 ms conforme a atividade e o servidor limpa reservas a cada 5 s. Não foram realizadas medições de resmon/CPU ou carga real.

## Verificações

- Sintaxe Lua validada com texluac; 422 verificações locais aprovadas com texlua.
- Casos testados: catálogo, transformação de offsets, seleção e categorias, reservas concorrentes, isolamento por buckets, cooldown, tokens, identificadores inválidos, coordenadas NaN/infinito, rotação de entidade, falha de native, área bloqueada, reinício do Core, resposta inválida, entrada/alternativa, troca de ação, cancelamento, câmera e limpeza.
- Comparação com a versão anterior: arquivos de catálogo, perfis, traduções, animação de câmera e target preservados; alterações pontuais de validação, tratamento de falhas, prompt e diagnóstico.
- O usuário confirmou o funcionamento do menu e das interações em versões anteriores e aprovou o ângulo final da câmera. Não houve execução desta distribuição no RedM durante a auditoria.
- Homologação a cargo do servidor: conferir a transição final, alinhamento e animações em diferentes mapas/personagens, RSG/VORP, OneSync, fork de ox_target, reentrada após reinícios e resmon. Siga TESTE.md.
