# Roteiro de Solução — WF-01 Emissão de Boletos

Fluxo responsável por registrar boletos no gateway PagaFácil a partir dos pedidos faturados dos clientes Rede Aurora Farmácias e Casa Ventura Materiais. Roda de hora em hora, das 8h às 19h.

## Como o fluxo funciona

1. Busca os pedidos faturados e ainda sem boleto no sistema do cliente.
2. Envia cada pedido para a API do PagaFácil.
3. Grava a linha digitável e o link do boleto de volta no sistema do cliente.
4. Registra o resultado da execução no banco de monitoramento.

Boletos que falham ficam na fila "boletos_pendentes" e são enviados novamente na próxima execução bem-sucedida.

## PGF-401 — Autenticação recusada

### Diagnóstico
1. Confira se as falhas começaram em um horário definido e se não há nenhuma execução bem-sucedida depois dele. Esse padrão indica problema de credencial, e não instabilidade do fornecedor.
2. Consulte a situação do PagaFácil no serviço de status de fornecedores. Se o fornecedor estiver operacional, a causa está do lado da Zephyr.
3. Verifique a data de geração do token atual. O token do PagaFácil vence 90 dias após ser gerado. O histórico de incidentes registra vencimentos anteriores e ajuda a prever o próximo.

### Solução
1. Solicitar ao Responsável por Credenciais a geração de um novo token no painel do PagaFácil. O analista de plantão não gera tokens.
2. Atualizar a credencial "PagaFácil API" no n8n. Nunca colar o token em nós de código ou em mensagens.
3. Executar o fluxo manualmente uma vez para validar.
4. Confirmar que a fila "boletos_pendentes" foi esvaziada.
5. Se o atraso passou de 2 horas, a Coordenação deve aprovar o aviso ao cliente.

### Prevenção
Registrar a data de vencimento do novo token na agenda da equipe com 7 dias de antecedência.

## PGF-429 — Limite de requisições

1. Verifique o tamanho do lote da execução. Lotes acima de 100 boletos causam o erro.
2. O fluxo aguarda 60 segundos e tenta novamente de forma automática. Nenhuma ação é necessária se a execução seguinte terminar com sucesso.
3. Se o erro se repetir por mais de 3 execuções seguidas, reduzir o tamanho do lote no nó "Dividir em Lotes" para 50 itens.

## PGF-422 — Dados do pagador inválidos

Não é falha da automação. Gerar a lista dos pedidos rejeitados e enviar ao cliente para correção do cadastro. O boleto é emitido na próxima execução depois da correção.
