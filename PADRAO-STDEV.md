# Padrão de entrega STDEV para RedM

Em cada projeto STDEV, consultar as versões atuais de stdev-core, stdev-mining, stdev-skinner e stdev-farming. Aplicar este roteiro ao concluir alterações.

1. Atender RSG Core e VORP Core via stdev-core. Conferir identificação, empregos, permissões, inventário, notificações, eventos de personagem, NUI e reinícios. Isolar integrações opcionais e documentar limitações.
2. Manter recompensas, custos, distâncias, limites e persistência sob validação do servidor. Testar simultaneidade, repetição, falta de espaço e falhas de gravação. Remover segredos e dependências obsoletas.
3. Se houver itens, entregar instalacao/rsg/itens.txt, instalacao/vorp/itens.sql e instalacao/vorp/itens-legado.sql. Preservar cadastros existentes. Documentar pesos, usabilidade e conflitos de registro.
4. Entregar PNGs transparentes 96 × 96 em instalacao/rsg/imagens e instalacao/vorp/imagens. Verificar a correspondência de todos os nomes com os cadastros. Incluir o esquema de referência em instalacao/db quando houver persistência.
5. Atualizar versão, manifesto e README em português com dependências, ordem de inicialização, caminhos de instalação e atualização. Incluir AUDITORIA.md, TESTE.md e testes reproduzíveis. Distinguir simulação de homologação em jogo.
6. Conferir o pacote e listar pendências. Quando o envio ao GitHub estiver autorizado, publicar no repositório do projeto e comparar o commit remoto com o local.

