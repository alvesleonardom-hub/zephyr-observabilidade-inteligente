# Zephyr — Observabilidade Inteligente

Sistema de monitoramento e apoio operacional para automações low-code, construído com **n8n**, **RAG**, **MCP** e **agentes de IA**.

> Projeto acadêmico da disciplina **Métricas e Monitoramento de Aplicações Low-Code** — UniFECAF.
> Autor: Leonardo Alves.
> A Zephyr Tecnologia, seus clientes e fornecedores são fictícios.

📄 **Documento teórico:** [Observabilidade_Inteligente_Leonardo_Alves.pdf](docs/Observabilidade_Inteligente_Leonardo_Alves.pdf)

---

## 1. Problema

A Zephyr Tecnologia opera automações low-code para clientes (emissão de boletos, sincronização de pedidos com ERP, confirmações por WhatsApp e integração com marketplace). Quando um fluxo falha, a equipe de Operações precisa consultar quatro lugares diferentes para entender o que houve:

| Informação | Onde fica |
|---|---|
| Registros de execução dos fluxos | Banco de dados (Supabase) |
| Documentação técnica e roteiros de solução | Google Drive |
| Histórico de incidentes resolvidos | Google Planilhas |
| Situação dos fornecedores externos | Serviço de status (API) |

A investigação é lenta e depende de quem conhece cada sistema.

## 2. Solução

Um conjunto de 7 workflows no n8n que reúne essas fontes e coloca um agente de IA para investigar as falhas:

- **Chat de operações:** a equipe pergunta em linguagem natural ("o fluxo de boletos está falhando, o que houve?") e recebe situação, classificação, causa provável, ação recomendada e as fontes usadas.
- **Alertas automáticos:** a cada 30 minutos o sistema procura fluxos com falhas seguidas, pede à IA uma análise e envia um e-mail de **aprovação humana** antes de abrir o incidente.
- **Monitoramento do próprio sistema:** cada interação do agente, cada alerta e cada falha de workflow é registrada, gerando indicadores de funcionamento.

## 3. Arquitetura

```mermaid
flowchart LR
    U[Equipe de Operações] -->|pergunta| CHAT[04 - Assistente de Operações<br/>Agente de IA]
    AG[05 - Alertas e Aprovação<br/>Agente de IA] -->|e-mail de aprovação| U

    CHAT -->|RAG| KBD[(kb_documentos<br/>pgvector)]
    AG -->|RAG| KBD
    CHAT -->|MCP| MCP[03 - Servidor MCP]
    AG -->|MCP| MCP

    MCP --> T1[consultar_execucoes]
    MCP --> T2[consultar_status_fornecedor]
    MCP --> T3[buscar_incidentes_semelhantes]

    T1 --> DB[(Supabase<br/>execucoes)]
    T2 --> API[02 - Status dos Fornecedores<br/>API simulada]
    T3 --> KBI[(kb_incidentes<br/>pgvector)]

    ING[01 - Ingestão] -->|embeddings| KBD
    ING -->|embeddings| KBI
    DRIVE[Google Drive<br/>documentação] --> ING
    SHEETS[Google Planilhas<br/>incidentes] --> ING

    SIM[07 - Simulador] --> DB
    CHAT --> LOG[(log_agente)]
    AG --> LOG
    ERR[06 - Captura de Erros] --> FAL[(falhas_sistema)]
```

### Workflows

| Workflow | Gatilho | Função |
|---|---|---|
| `01-ingestao-base-conhecimento` | Manual | Lê os documentos do Drive e os incidentes da planilha, divide em trechos, gera embeddings com o Gemini e grava no Supabase (pgvector) |
| `02-status-fornecedores` | Webhook (GET) | API simulada que devolve a situação de cada fornecedor externo |
| `03-servidor-mcp` | MCP Server Trigger | Publica 3 ferramentas por MCP, protegidas por token Bearer |
| `04-assistente-operacoes` | Chat | Agente que investiga falhas usando RAG e as ferramentas MCP; registra cada interação |
| `05-alertas-aprovacao` | A cada 30 min | Detecta fluxos críticos, gera análise estruturada pela IA e pede aprovação por e-mail antes de abrir incidente |
| `06-captura-erros` | Error Trigger | Registra e avisa por e-mail qualquer falha inesperada dos outros workflows |
| `07-simulador-execucoes` | A cada hora | Gera novas execuções dos fluxos monitorados, mantendo os dados atualizados |

### Principais nós

- **AI Agent** (workflows 04 e 05): orquestra a investigação. Limite de 8 iterações e saída de erro tratada.
- **Supabase Vector Store** (01, 03, 04, 05): grava e busca trechos por similaridade semântica (modo *Retrieve as Tool*).
- **MCP Server Trigger** (03) e **MCP Client Tool** (04, 05): publicação e consumo das ferramentas pelo protocolo MCP.
- **Structured Output Parser** (05): obriga a IA a responder em JSON com título, categoria, gravidade, causa, ação e fontes.
- **Gmail — Send and wait for response** (05): envia o pedido de aprovação e pausa o workflow até a decisão humana.
- **HTTP Request** (03, 05): chama funções do banco pela API do Supabase (`/rest/v1/rpc/...`).
- **Error Trigger** (06): captura falhas de todos os workflows.

## 4. Tecnologias

| Componente | Tecnologia |
|---|---|
| Orquestração | n8n (auto-hospedado em Docker) |
| Modelo de linguagem | Google Gemini `gemini-3.5-flash-lite` |
| Embeddings | Google Gemini `gemini-embedding-001` (3072 dimensões) |
| Banco de dados e base vetorial | Supabase (PostgreSQL + pgvector) |
| Protocolo de ferramentas | MCP (Model Context Protocol) |
| Fontes de conhecimento | Google Drive (6 documentos) e Google Planilhas (16 incidentes) |
| Notificação e aprovação | Gmail |

## 5. Estrutura do repositório

```
├── workflows/           7 workflows do n8n (JSON)
├── supabase/            scripts SQL, numerados na ordem de execução
├── base_conhecimento/   documentação técnica fictícia (vai para o Google Drive)
├── dados/               histórico de incidentes (vai para o Google Planilhas)
└── docs/imagens/        capturas de tela
```

## 6. Configuração

### Pré-requisitos

- n8n em versão com os nós MCP (*MCP Server Trigger* e *MCP Client Tool*)
- Conta no Supabase (plano gratuito)
- Chave da API do Gemini (Google AI Studio, plano gratuito)
- Projeto no Google Cloud com as APIs do Drive, Sheets e Gmail ativadas

### 6.1 Supabase

1. Crie um projeto.
2. No **SQL Editor**, execute os scripts da pasta `supabase/`, **um por vez e nesta ordem**:

| Script | O que faz |
|---|---|
| `01_estrutura_supabase.sql` | Tabelas, bases vetoriais, funções de busca, visões, RLS e permissões |
| `02_carga_historico.sql` | Cerca de 800 execuções históricas |
| `03_cenario_demonstracao.sql` | Falhas "de hoje" com horários relativos ao momento da execução (rodar de novo antes de cada demonstração) |
| `04_funcao_resumo_execucoes.sql` | Função usada pela ferramenta `consultar_execucoes` |
| `05_funcoes_alertas.sql` | Detecção de fluxos críticos, solicitação e decisão de incidentes |
| `06_tabela_falhas_sistema.sql` | Registro de falhas dos workflows e visão de indicadores |

3. Em **Project Settings**, copie a **Project URL** (`https://SEU_PROJETO.supabase.co`) e a chave **Secret** (`sb_secret_...`).

### 6.2 Google

1. **Gemini:** no Google AI Studio, gere uma chave de API.
2. **OAuth:** no Google Cloud, ative as APIs **Google Drive**, **Google Sheets** e **Gmail**, configure a tela de consentimento (público externo) e crie um cliente OAuth do tipo **Aplicativo da Web**, com o URI de redirecionamento exibido pelo n8n (`http://localhost:5678/rest/oauth2-credential/callback`).
   - Com o app em **modo de teste**, adicione seu e-mail em *Usuários de teste*. Nesse modo a autorização expira a cada 7 dias: reconecte as credenciais Google no n8n quando necessário.
3. **Drive:** crie uma pasta e envie os 6 arquivos de `base_conhecimento/`. Não coloque outros arquivos nela.
4. **Planilhas:** crie a planilha **Incidentes Zephyr** importando `dados/incidentes_historicos.csv` (a aba deve se chamar `incidentes_historicos`).

### 6.3 Credenciais no n8n

Crie as credenciais abaixo. Os nomes usados nos workflows estão entre parênteses:

| Tipo | Conteúdo |
|---|---|
| Supabase API (*Supabase account*) | Host = Project URL (sem `/rest/v1`), Secret Key = `sb_secret_...` |
| Google Gemini(PaLM) API (*Google Gemini(PaLM) Api account*) | Chave do AI Studio |
| Google Drive OAuth2 (*Google Drive account*) | Cliente OAuth |
| Google Sheets OAuth2 (*Google Sheets account*) | Cliente OAuth |
| Gmail OAuth2 (*Gmail account*) | Cliente OAuth |
| Bearer Auth (*Bearer Auth account*) | Token longo e aleatório, usado pelo servidor e pelos clientes MCP |

### 6.4 Importar e ajustar os workflows

1. Importe os 7 arquivos de `workflows/` (**Workflows → Import from File**).
2. Em cada workflow, selecione as credenciais nos nós que indicarem pendência.
3. Substitua os marcadores:

| Marcador | Onde | Trocar por |
|---|---|---|
| `SEU_PROJETO` | Workflows 03 e 05 (URLs `/rest/v1/rpc/...`) | Código do seu projeto Supabase |
| `SEU_EMAIL@exemplo.com` | Workflows 05 e 06 (nós do Gmail) | E-mail que recebe alertas e aprovações |
| `ID_DA_PASTA_BASE_DE_CONHECIMENTO` | Workflow 01, nó *Buscar documentos* | Pasta do Drive |
| `ID_DA_PLANILHA_INCIDENTES_ZEPHYR` | Workflow 01, nó *Ler incidentes* | Planilha de incidentes |

4. Nos workflows 02, 03, 04, 05 e 07, abra **⋯ → Settings** e defina **Error Workflow = 06 - Captura de Erros**.
5. Publique (**Publish**) os workflows 02, 03, 04, 05, 06 e 07.
6. Execute o workflow **01** uma única vez e confira no Supabase:

```sql
select 'documentos', count(*) from kb_documentos
union all select 'incidentes', count(*) from kb_incidentes;
-- esperado: 22 trechos de documentos e 16 incidentes
```

Para executar a ingestão de novo, limpe antes as bases com `truncate kb_documentos, kb_incidentes;`, para não duplicar trechos.

### Observações

- Nos nós de **embeddings** e de **modelo de chat**, o modelo está informado por **expressão** (`models/gemini-embedding-001` e `models/gemini-3.5-flash-lite`), porque o menu de modelos do nó pode não carregar.
- O modelo de embeddings deve ser o mesmo na ingestão e nas buscas. Se trocar de modelo, ajuste a dimensão `vector(3072)` no script 01 e refaça a ingestão.
- No plano gratuito, o Gemini pode devolver erros **429** (limite por minuto) e **503** (modelo sobrecarregado). O modelo *Flash-Lite* foi escolhido por ser menos disputado.

## 7. Como usar

### Chat de operações

No workflow 04, use **Open chat** (ou a URL pública do Chat Trigger). Exemplos de perguntas:

- *O fluxo de boletos está falhando hoje. O que está acontecendo?*
- *Por que os pedidos estão dando erro no ERP?*
- *O que significa o erro MKH-500 do marketplace e como resolver?*
- *Como estão os fluxos nas últimas 24 horas?*

Antes de testar, execute `03_cenario_demonstracao.sql` para criar falhas recentes.

### Alertas com aprovação humana

1. Execute `03_cenario_demonstracao.sql` (ele também limpa os incidentes de testes anteriores).
2. Execute o workflow 05 (ou aguarde o agendamento).
3. Abra o e-mail recebido e clique em **Aprovar abertura** ou **Recusar**. O link aponta para o n8n (`localhost`), então deve ser aberto no computador onde o n8n roda.
4. Confira o resultado: `select codigo, gravidade, status from incidentes;`

### Simulador

O workflow 07 grava uma execução por fluxo a cada hora. No nó *Gerar execuções*, a constante `TOKEN_PAGAFACIL_VALIDO` simula a renovação do token: com `true`, o WF-01 volta a funcionar.

## 8. Evidências de funcionamento

### Exemplo 1 — Investigação de falha (chat)

**Entrada:** *O fluxo de boletos está falhando hoje. O que está acontecendo?*

**Saída (resumo):**
> **Situação:** 8 execuções nas últimas 24 horas, com 1 sucesso e 7 falhas (taxa de sucesso de 12,5%), todas com o código `PGF-401` ("401 Unauthorized: token de API inválido ou expirado"), afetando Casa Ventura Materiais e Rede Aurora Farmácias. O fornecedor PagaFácil está operacional.
> **Classificação:** credencial — gravidade P1 (todos os boletos de vários clientes, sem nenhuma execução bem-sucedida após o início das falhas).
> **Causa provável:** token de API do PagaFácil expirado (validade de 90 dias), revogado ou alterado no n8n.
> **Ação recomendada:** solicitar ao Responsável por Credenciais um novo token, atualizar a credencial no n8n, reprocessar a fila `boletos_pendentes` e avisar os clientes sobre o atraso.
> **Aprovação humana:** o reprocessamento em lote e a troca de credenciais exigem aprovação da Coordenação de Operações.
> **Fontes:** registros de execução, `02-catalogo-de-erros.md`, `03-roteiro-emissao-de-boletos.md`, incidentes INC-2026-055 e INC-2026-034.

Ferramentas usadas: `consultar_execucoes`, `consultar_status_fornecedor`, `buscar_documentacao`, `buscar_incidentes_semelhantes`.

### Exemplo 2 — Informação insuficiente

**Entrada:** *O que significa o erro MKH-500 do marketplace e como resolver?*

**Saída:**
> Não encontrei informação suficiente na documentação técnica oficial sobre o significado e o roteiro de resolução do erro MKH-500, pois o fluxo WF-04 (Integração com Marketplace) ainda não está catalogado na documentação. Sugiro procurar a Coordenação de Operações.

O agente reconhece a ausência de base em vez de inventar uma resposta.

### Exemplo 3 — Alerta com aprovação

**Entrada (detecção automática):** WF-01 com 3 falhas seguidas (`PGF-401`).

**Saída da IA (JSON estruturado):**
```json
{
  "titulo": "Falha de Autenticação PGF-401 no Fluxo WF-01 (Emissão de Boletos)",
  "categoria": "credencial",
  "gravidade": "P1",
  "causa_provavel": "Token de API do PagaFácil expirado ou inválido (validade de 90 dias), conforme histórico de incidentes semelhantes (INC-2026-055 e INC-2026-034). O fornecedor PagaFácil está operacional, descartando instabilidade externa."
}
```
Resultado: e-mail de aprovação enviado; decisão registrada na tabela `incidentes` (testados os caminhos **aprovado** e **recusado**).

### Capturas de tela

| Evidência | Arquivo |
|---|---|
| Visão geral dos workflows no n8n | `docs/imagens/01-workflows.png` |
| Resposta do agente no chat | `docs/imagens/02-chat-investigacao.png` |
| E-mail de aprovação | `docs/imagens/03-email-aprovacao.png` |
| Indicadores no Supabase | `docs/imagens/04-indicadores.png` |

## 9. Indicadores

Cada interação gera uma linha em `log_agente` (tempo de processamento, sucesso, ferramentas usadas, consultas à base de conhecimento, citação de fonte, resposta sem informação e decisão humana). As falhas dos workflows vão para `falhas_sistema`.

```sql
select * from vw_indicadores_sistema;   -- visão geral dos últimos 7 dias
select * from vw_indicadores_agente;    -- indicadores do agente por dia
select * from vw_saude_fluxos_24h;      -- saúde dos fluxos monitorados
```

Resultados obtidos nos testes (7 dias):

| Indicador | Valor |
|---|---|
| Interações (chat + alertas) | 9 |
| Taxa de sucesso do agente | 88,9% |
| Tempo médio de resposta | 8,9 s |
| Respostas com fonte citada | 75% |
| Respostas "sem informação" | 12,5% |
| Alertas analisados / aprovados / recusados | 2 / 1 / 1 |
| Falhas de workflows registradas | 1 |

## 10. Confiabilidade

- **Ramo de erro nos agentes:** se a IA falhar, o usuário recebe uma mensagem clara e a falha é gravada em `log_agente` com o motivo.
- **Captura global de erros:** o workflow 06 registra e avisa por e-mail falhas inesperadas de qualquer workflow.
- **Limite de iterações:** os agentes param após 8 passos, evitando repetições sem fim.
- **Sem alertas repetidos:** um fluxo com incidente pendente, aberto ou recusado nas últimas 24 horas não gera novo alerta.
- **Respostas fundamentadas:** o agente só usa dados das ferramentas, cita as fontes e declara quando não há informação suficiente.
- **Supervisão humana:** a abertura de incidentes depende de aprovação por e-mail; a IA apenas recomenda.

## 11. Segurança

- **Credenciais só no n8n.** Nenhuma chave aparece nos workflows exportados nem neste repositório. Nunca coloque chaves em nós de código, prints ou vídeos.
- **Chave secreta do Supabase** (`sb_secret_...`) usada apenas no servidor (n8n). Se vazar, gere uma nova em *Project Settings → API Keys* e apague a antiga.
- **RLS ativado** em todas as tabelas, sem políticas para a chave pública. As funções do banco têm a execução revogada para os papéis `anon` e `authenticated`.
- **Servidor MCP protegido por token Bearer.** Requisições sem o token são recusadas.
- **Acesso Google restrito:** app OAuth em modo de teste, liberado só para usuários autorizados.
- **Limites para a IA:** o agente não executa ações, não acessa credenciais e não altera dados de clientes. Ações relevantes exigem aprovação humana.
- **Dados pessoais removidos** dos arquivos públicos e substituídos por marcadores.

## 12. Evolução

- Integrar fontes reais: API de execuções do próprio n8n, páginas de status de fornecedores e sistema de chamados.
- Painel de indicadores (Looker Studio ou Grafana) sobre as visões do Supabase.
- Avaliação da qualidade das respostas pelos usuários (coluna `avaliacao` já prevista).
- Novos agentes especializados (por fornecedor ou por cliente) reutilizando o mesmo servidor MCP.
- Hospedagem com HTTPS para acesso fora da rede local.
