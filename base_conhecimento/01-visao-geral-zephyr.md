# Zephyr Tecnologia — Visão Geral da Operação

Documento interno da equipe de Operações. Versão 3.2 — atualizado em novembro de 2026.

## Quem somos

A Zephyr Tecnologia desenvolve e opera automações low-code para pequenas e médias empresas. Os fluxos rodam na plataforma n8n mantida pela Zephyr e se conectam aos sistemas dos clientes e a fornecedores externos (gateway de pagamento, ERP, API de WhatsApp e marketplace).

A equipe de Operações é responsável por acompanhar as execuções, investigar falhas e manter os clientes informados. O plantão funciona de segunda a sábado, das 7h às 22h. Fora desse horário, apenas incidentes de gravidade P1 acionam o responsável de sobreaviso.

## Fluxos em operação

| Código | Fluxo | Clientes | Fornecedor | Frequência |
|---|---|---|---|---|
| WF-01 | Emissão de Boletos | Rede Aurora Farmácias, Casa Ventura Materiais | PagaFácil | De hora em hora, das 8h às 19h |
| WF-02 | Sincronização de Pedidos com ERP | Casa Ventura Materiais, Ótica Lumen | NexoERP | A cada hora, 24 horas por dia |
| WF-03 | Confirmação de Pedidos por WhatsApp | Ótica Lumen, Rede Aurora Farmácias | ZapLink | De hora em hora, das 8h às 20h |
| WF-04 | Integração com Marketplace | Doce Trigo Padaria | MercaHub | A cada 3 horas |

O WF-04 foi implantado em outubro de 2026 e ainda está em período de estabilização. A documentação de suporte desse fluxo ainda não foi escrita.

## Fornecedores externos

- **PagaFácil** — gateway de pagamento usado para registrar boletos. Autenticação por token de API com validade de 90 dias. Limite de 100 requisições por minuto.
- **NexoERP** — sistema de gestão (ERP) dos clientes Casa Ventura e Ótica Lumen. Possui janela de manutenção diária entre 2h e 3h, quando a API pode ficar lenta ou indisponível.
- **ZapLink** — provedor da API oficial de WhatsApp. Limite de 80 mensagens por segundo e cota diária por número remetente. Mensagens iniciadas pela empresa exigem modelo (template) aprovado.
- **MercaHub** — marketplace onde a Doce Trigo Padaria vende produtos.

## Equipe e papéis

- **Analista de Operações (plantão)** — primeira análise das falhas, reprocessamentos simples e abertura de incidentes.
- **Coordenação de Operações** — aprova abertura de incidentes P1 e P2, reprocessamentos em lote e comunicações aos clientes.
- **Responsável por Credenciais** — único papel autorizado a gerar, renovar ou revogar tokens e senhas de fornecedores.

## Acordos de nível de serviço (SLA)

- Incidente P1: primeira resposta em até 15 minutos e solução ou contorno em até 2 horas.
- Incidente P2: primeira resposta em até 1 hora e solução em até 8 horas.
- Incidentes P3 e P4: tratados no próximo dia útil.
- Clientes devem ser avisados sempre que um atraso passar de 2 horas em boletos ou pedidos.

## Onde ficam as informações

- Registros de execução dos fluxos: banco de dados de monitoramento (tabela de execuções).
- Documentação técnica e roteiros de solução: pasta "Base de Conhecimento" no Google Drive.
- Histórico de incidentes resolvidos: planilha "Incidentes Zephyr".
- Situação dos fornecedores: serviço interno de status de fornecedores.
