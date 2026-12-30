# Catálogo de Códigos de Erro

Referência rápida dos códigos registrados pelos fluxos da Zephyr. Cada código aponta para o roteiro de solução correspondente.

## Fluxo WF-01 — Emissão de Boletos (PagaFácil)

### PGF-401 — Autenticação recusada
- **Significado:** o PagaFácil recusou o token de API enviado pelo fluxo.
- **Causas comuns:** token vencido (validade de 90 dias), token revogado manualmente no painel do PagaFácil ou credencial alterada no n8n.
- **Sinal típico:** todas as execuções passam a falhar a partir de um mesmo horário, sem nenhuma execução bem-sucedida depois.
- **Gravidade sugerida:** P1 quando afeta todos os boletos de um cliente.
- **Roteiro:** Roteiro de Solução — Emissão de Boletos, seção PGF-401.

### PGF-429 — Limite de requisições excedido
- **Significado:** o fluxo enviou mais de 100 requisições por minuto.
- **Causas comuns:** lote de boletos acima de 100 itens enviado de uma vez, normalmente no fechamento do mês.
- **Gravidade sugerida:** P3. O fluxo tenta novamente após 60 segundos.

### PGF-422 — Dados do pagador inválidos
- **Significado:** CPF ou CNPJ inválido ou endereço incompleto.
- **Causas comuns:** cadastro incompleto no sistema do cliente.
- **Gravidade sugerida:** P4. Não é falha da automação; o cliente deve corrigir o cadastro.

## Fluxo WF-02 — Sincronização de Pedidos com ERP (NexoERP)

### NXO-TIMEOUT — Tempo de resposta esgotado
- **Significado:** a API do NexoERP não respondeu em 30 segundos.
- **Causas comuns:** janela de manutenção diária (2h às 3h), lentidão no servidor do ERP ou volume alto de pedidos.
- **Sinal típico:** falhas intermitentes, concentradas de madrugada, com execuções bem-sucedidas entre elas.
- **Gravidade sugerida:** P3 se restrito à janela de manutenção; P2 se ocorrer em horário comercial por mais de 1 hora.

### NXO-409 — Pedido duplicado
- **Significado:** o ERP já possui um pedido com o mesmo número.
- **Causas comuns:** reprocessamento manual de uma execução que já tinha sido concluída.
- **Gravidade sugerida:** P4. Nenhuma ação no ERP; registrar e ignorar.

### NXO-422 — Campo obrigatório ausente
- **Significado:** o ERP rejeitou o pedido por falta de um campo obrigatório.
- **Causas comuns:** atualização de versão do NexoERP que tornou um campo obrigatório (exemplo: centro de custo).
- **Gravidade sugerida:** P2, pois todos os pedidos novos falham até o mapeamento ser corrigido.

## Fluxo WF-03 — Confirmação por WhatsApp (ZapLink)

### ZPL-429 — Limite de mensagens excedido
- **Significado:** a cota de envio do número remetente foi atingida.
- **Causas comuns:** campanhas do cliente disparadas no mesmo número, principalmente às segundas-feiras pela manhã.
- **Gravidade sugerida:** P3. As mensagens ficam na fila e são reenviadas.

### ZPL-TPL — Modelo de mensagem não aprovado
- **Significado:** o modelo (template) usado foi pausado ou reprovado pela Meta.
- **Causas comuns:** alteração de texto do modelo sem nova aprovação ou denúncias de usuários.
- **Gravidade sugerida:** P2. Nenhuma confirmação é enviada até a troca do modelo.

### ZPL-404 — Número sem WhatsApp
- **Significado:** o telefone do consumidor não possui WhatsApp.
- **Gravidade sugerida:** P4. Falha esperada, sem ação.

## Fluxo WF-04 — Integração com Marketplace (MercaHub)

Ainda não catalogado. Fluxo em estabilização.
