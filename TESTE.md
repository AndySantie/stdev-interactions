# Testes reprodutíveis — STDEV Interactions 1.0.0

## Automatizados (fora do RedM)

Na raiz do recurso, com Lua 5.4:

```sh
lua tests/run.lua
find . -name '*.lua' -exec luac -p {} \;
```

No ambiente de auditoria foram usados `texlua tests/run.lua` e `texluac -p` em todos os arquivos Lua. Resultado: 422 verificações aprovadas, 310 modelos cadastrados, 9 zonas e 44 grupos de target simulados.

Os mocks percorrem o cliente e o servidor reais, substituindo as natives, transporte Core e ox_target por implementações controladas. Não simulam renderização, movimentação real do ped ou frameworks completos.

## Homologação (repetir no RSG e VORP)

1. Inicie um framework, inventário, Core, OneSync e ox_target conforme README. Inicie o recurso, entre com um personagem e confira F8/console.
2. Aponte ALT para cadeiras, banco, sofá, cama, beliche, banheira, piano e instrumento. Confira menus contextuais, ações principais diretas, categorias e Voltar. Sem painel e sem opções duplicadas.
3. Sente em cada posição, incluindo lugares adjacentes. Confira a entrada animada sem caminhada indefinida, offset/heading corretos e alternativa direta apenas quando necessário.
4. Partindo da câmera inclinada para o chão, veja a transição de 1,5 segundo para a vista frontal. Repita junto a paredes e mesas. Mover o mouse, levantar, trocar de ação ou mudar para primeira pessoa deve interromper a transição, sem nova tentativa naquela sessão.
5. Teste trocar ação sentado, beber/fumar e levantar por ALT, Backspace e /levantar. Repita entrando em combate, desmontando a sessão com morte, mudança de personagem, veículo ou prop removido.
6. Com dois jogadores, mesmo lugar deve bloquear a segunda reserva; lugares adjacentes e buckets diferentes devem funcionar. Verifique fechamento após desconexão e expiração.
7. Teste prop de rede movido/rotacionado e áreas bloqueadas. Desative AllowStaticMapObjects para testar a política restritiva sem objetos estáticos.
8. Para testar falhas de entrada, desative SmoothScenarioEntry e confirme o modo direto. Depois retorne ao padrão. Teste Config.SeatCamera.Enabled=false, TransitionMs=0 e 1500, sem alterar offsets.
9. Reinicie stdev-interactions, ox_target e Core conforme instruções de dependência. Confirme que não há menus duplicados, prompts órfãos ou reservas antigas.
10. Valide banhos/danças e modelos adicionais em docs/CATALOGO.md; confirme que não há alterações de inventário, dinheiro ou status. Ajuste os offsets conforme o mapa.
11. Meça resmon e latência em repouso, com ALT em uso e com jogadores simultâneos; registre os valores reais.

Para suporte, habilite temporariamente Config.DevMode=true, reinicie, reproduza a falha e consulte /interacoesdiag no F8. Volte a false após o diagnóstico.
