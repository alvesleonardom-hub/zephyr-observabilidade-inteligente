# Roteiro de Solução — WF-02 Sincronização de Pedidos com ERP

Fluxo que envia os pedidos das lojas virtuais da Casa Ventura Materiais e da Ótica Lumen para o NexoERP, onde são faturados e separados para entrega. Roda a cada hora, 24 horas por dia.

## Como o fluxo funciona

1. Lê os pedidos novos da loja virtual do cliente.
2. Converte os campos para o formato do NexoERP (mapeamento de campos).
3. Envia o pedido à API do NexoERP com tempo limite de 30 segundos.
4. Registra o número do pedido no ERP e o resultado da execução.

## NXO-TIMEOUT — Tempo de resposta esgotado

### Diagnóstico
1. Verifique o horário das falhas. Falhas entre 2h e 3h coincidem com a janela de manutenção diária do NexoERP e são esperadas.
2. Consulte a situação do NexoERP no serviço de status de fornecedores. Situação "degradado" indica lentidão do lado do fornecedor.
3. Verifique se existem execuções bem-sucedidas entre as falhas. Falhas intermitentes indicam lentidão; falhas contínuas indicam indisponibilidade.

### Solução
- **Dentro da janela de manutenção:** nenhuma ação. Os pedidos são enviados na execução seguinte.
- **Fora da janela, fornecedor degradado:** aguardar até 1 hora. Se continuar, abrir incidente P2 com o NexoERP e avisar a Coordenação.
- **Fora da janela, fornecedor operacional:** verificar o volume de pedidos da execução. Volumes acima de 200 pedidos podem ultrapassar o tempo limite; dividir o envio em lotes menores.

## NXO-409 — Pedido duplicado

Ocorre quando uma execução já concluída é reprocessada manualmente. Não reenviar o pedido. Registrar a ocorrência e confirmar no ERP que o pedido original existe.

## NXO-422 — Campo obrigatório ausente

1. Ler a mensagem de erro completa para identificar o campo (exemplo: "centro_custo").
2. Conferir no comunicado de versão do NexoERP se o campo passou a ser obrigatório.
3. Ajustar o mapeamento de campos no nó "Converter Pedido" com o valor padrão combinado com o cliente.
4. Reprocessar os pedidos rejeitados. Reprocessamentos em lote exigem aprovação da Coordenação.
