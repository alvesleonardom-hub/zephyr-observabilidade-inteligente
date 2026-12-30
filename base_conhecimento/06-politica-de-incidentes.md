# Política de Incidentes e Aprovações

Define como a equipe de Operações classifica falhas, quando abre incidentes e quais ações exigem aprovação humana. Vale também para os assistentes de IA usados pela equipe.

## Classificação de gravidade

| Gravidade | Critério | Exemplos |
|---|---|---|
| **P1 — Crítica** | Fluxo totalmente parado, afetando faturamento ou todos os clientes do fluxo. Cinco ou mais falhas seguidas, ou falhas contínuas por mais de 30 minutos. | Boletos sem emissão por token vencido |
| **P2 — Alta** | Falhas intermitentes acima de 20% das execuções em 1 hora, em horário comercial, ou funcionalidade importante interrompida. | ERP lento em horário comercial; modelo de WhatsApp pausado |
| **P3 — Média** | Falhas isoladas com nova tentativa automática e sem impacto percebido pelo cliente. | Limite de mensagens; manutenção noturna do ERP |
| **P4 — Baixa** | Falhas esperadas ou causadas por dados do cliente. | Pedido duplicado; CPF inválido |

## Quando abrir um incidente

- Sempre para P1 e P2.
- Para P3, apenas se a mesma falha se repetir por mais de 3 dias seguidos.
- Nunca para P4. Basta registrar a ocorrência.

Todo incidente deve conter: fluxo afetado, clientes afetados, código do erro, horário de início, gravidade, causa provável e ação recomendada.

## Ações que exigem aprovação humana

Nenhuma das ações abaixo pode ser executada sem aprovação registrada da Coordenação de Operações:

1. Abrir incidente P1 ou P2.
2. Reprocessar execuções em lote (mais de 10 itens).
3. Enviar comunicação a clientes.
4. Alterar mapeamentos de campos ou configurações de fluxos em produção.

Ações que **nunca** são executadas por assistentes de IA, mesmo com aprovação: gerar, ler, renovar ou revogar credenciais e tokens; excluir registros de execução; alterar dados nos sistemas dos clientes.

## Regras para respostas e recomendações

- Toda recomendação deve indicar a fonte (documento, registro de execução ou incidente anterior).
- Quando não houver informação suficiente na documentação ou nos registros, a resposta deve dizer isso claramente e sugerir quem procurar. Suposições não podem ser apresentadas como fatos.
- Informações de clientes devem ser usadas apenas para a investigação e nunca repassadas a outros clientes.

## Encerramento

O incidente é encerrado quando o fluxo volta a ter execuções bem-sucedidas por pelo menos 2 horas seguidas. O registro final deve conter causa raiz, solução aplicada e tempo total de resolução, e é copiado para a planilha "Incidentes Zephyr".
