# Roteiro de Solução — WF-03 Confirmação de Pedidos por WhatsApp

Fluxo que envia ao consumidor final a confirmação do pedido e o código de rastreio por WhatsApp, usando a API do ZapLink. Atende a Ótica Lumen e a Rede Aurora Farmácias. Roda de hora em hora, das 8h às 20h.

## Como o fluxo funciona

1. Busca os pedidos confirmados na última hora.
2. Monta a mensagem a partir do modelo aprovado "confirmacao_pedido_v3".
3. Envia pela API do ZapLink.
4. Registra o resultado da execução. Mensagens não enviadas voltam para a fila.

## ZPL-429 — Limite de mensagens excedido

### Diagnóstico
1. Verifique o dia e o horário. O erro é comum às segundas-feiras pela manhã, quando os clientes disparam campanhas de marketing pelo mesmo número remetente.
2. Consulte a situação do ZapLink no serviço de status de fornecedores.

### Solução
1. As mensagens ficam na fila e são reenviadas automaticamente na execução seguinte.
2. Se o erro durar mais de 3 horas, sugerir ao cliente o uso de um número remetente separado para campanhas. Essa comunicação precisa de aprovação da Coordenação.

## ZPL-TPL — Modelo de mensagem não aprovado

1. Acessar o painel do ZapLink e verificar a situação do modelo "confirmacao_pedido_v3".
2. Se estiver pausado ou reprovado, trocar no fluxo para o modelo reserva "confirmacao_pedido_v2", que segue aprovado.
3. Abrir incidente P2 e avisar o cliente, pois as confirmações deixaram de ser enviadas.

## ZPL-404 — Número sem WhatsApp

Falha esperada. O consumidor recebe a confirmação por e-mail, enviada pelo sistema do próprio cliente. Nenhuma ação da Zephyr.
