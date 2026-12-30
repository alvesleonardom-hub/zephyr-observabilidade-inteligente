-- =====================================================================
-- Zephyr Tecnologia — Observabilidade Inteligente
-- Script 1: estrutura do banco (rodar no SQL Editor do Supabase)
-- =====================================================================

-- Extensão de vetores (pgvector)
create extension if not exists vector;

-- ---------------------------------------------------------------------
-- 1. Registros de execução dos fluxos monitorados
-- ---------------------------------------------------------------------
create table if not exists execucoes (
  id            bigserial primary key,
  fluxo_codigo  text        not null,               -- WF-01, WF-02...
  fluxo_nome    text        not null,
  cliente       text        not null,
  fornecedor    text        not null,
  status        text        not null check (status in ('sucesso','erro')),
  codigo_erro   text,                               -- PGF-401, NXO-TIMEOUT...
  mensagem      text,
  itens         integer     default 0,              -- boletos, pedidos ou mensagens no lote
  duracao_ms    integer     not null,
  iniciado_em   timestamptz not null default now(),
  origem_registro text      not null default 'simulador'  -- historico, cenario ou simulador
);
create index if not exists idx_execucoes_data  on execucoes (iniciado_em desc);
create index if not exists idx_execucoes_fluxo on execucoes (fluxo_codigo, iniciado_em desc);

-- ---------------------------------------------------------------------
-- 2. Situação dos fornecedores (lida pelo serviço de status simulado)
-- ---------------------------------------------------------------------
create table if not exists status_fornecedores (
  fornecedor    text primary key,
  situacao      text not null check (situacao in ('operacional','degradado','fora_do_ar')),
  mensagem      text,
  atualizado_em timestamptz not null default now()
);

insert into status_fornecedores (fornecedor, situacao, mensagem) values
  ('PagaFácil', 'operacional', 'Todos os serviços funcionando normalmente.'),
  ('NexoERP',   'degradado',   'Lentidão na API de pedidos desde a madrugada. Equipe do fornecedor investigando.'),
  ('ZapLink',   'operacional', 'Todos os serviços funcionando normalmente.'),
  ('MercaHub',  'operacional', 'Todos os serviços funcionando normalmente.')
on conflict (fornecedor) do update
  set situacao = excluded.situacao, mensagem = excluded.mensagem, atualizado_em = now();

-- ---------------------------------------------------------------------
-- 3. Incidentes abertos pelo sistema (após aprovação humana)
-- ---------------------------------------------------------------------
create table if not exists incidentes (
  id              bigserial primary key,
  codigo          text unique,                       -- INC-2026-xxx
  aberto_em       timestamptz not null default now(),
  fluxo           text not null,
  clientes        text,
  codigo_erro     text,
  gravidade       text check (gravidade in ('P1','P2','P3','P4')),
  titulo          text not null,
  causa_provavel  text,
  acao_recomendada text,
  status          text not null default 'aguardando_aprovacao'
                  check (status in ('aguardando_aprovacao','aberto','recusado','encerrado')),
  aprovado_por    text,
  aprovado_em     timestamptz
);

-- ---------------------------------------------------------------------
-- 4. Log do agente (base dos indicadores de monitoramento)
-- ---------------------------------------------------------------------
create table if not exists log_agente (
  id                   bigserial primary key,
  criado_em            timestamptz not null default now(),
  origem               text not null check (origem in ('chat','alerta','relatorio')),
  pergunta             text,
  resposta             text,
  sucesso              boolean not null default true,
  erro                 text,
  duracao_ms           integer,
  trechos_recuperados  integer default 0,
  citou_fonte          boolean default false,
  sem_informacao       boolean default false,
  ferramentas_usadas   text[],
  avaliacao            smallint check (avaliacao between 1 and 5),
  aprovacao            text check (aprovacao in ('nao_necessaria','pendente','aprovada','recusada'))
);
create index if not exists idx_log_agente_data on log_agente (criado_em desc);

-- ---------------------------------------------------------------------
-- 5. Bases vetoriais (RAG)
--    ATENÇÃO: 3072 é a dimensão do modelo gemini-embedding-001.
--    Se usar outro modelo de embeddings, troque o número nas 4 ocorrências.
-- ---------------------------------------------------------------------
create table if not exists kb_documentos (
  id        bigserial primary key,
  content   text,
  metadata  jsonb,
  embedding vector(3072)
);

create table if not exists kb_incidentes (
  id        bigserial primary key,
  content   text,
  metadata  jsonb,
  embedding vector(3072)
);

-- Funções de busca por similaridade (formato esperado pelo nó Supabase Vector Store do n8n)
create or replace function match_kb_documentos (
  query_embedding vector(3072),
  match_count int default null,
  filter jsonb default '{}'
) returns table (id bigint, content text, metadata jsonb, similarity float)
language plpgsql as $$
#variable_conflict use_column
begin
  return query
  select id, content, metadata, 1 - (kb_documentos.embedding <=> query_embedding) as similarity
  from kb_documentos
  where metadata @> filter
  order by kb_documentos.embedding <=> query_embedding
  limit match_count;
end;
$$;

create or replace function match_kb_incidentes (
  query_embedding vector(3072),
  match_count int default null,
  filter jsonb default '{}'
) returns table (id bigint, content text, metadata jsonb, similarity float)
language plpgsql as $$
#variable_conflict use_column
begin
  return query
  select id, content, metadata, 1 - (kb_incidentes.embedding <=> query_embedding) as similarity
  from kb_incidentes
  where metadata @> filter
  order by kb_incidentes.embedding <=> query_embedding
  limit match_count;
end;
$$;

-- ---------------------------------------------------------------------
-- 6. Visões para indicadores
-- ---------------------------------------------------------------------

-- Saúde dos fluxos nas últimas 24 horas
create or replace view vw_saude_fluxos_24h with (security_invoker = true) as
select
  fluxo_codigo,
  fluxo_nome,
  count(*)                                              as execucoes,
  count(*) filter (where status = 'sucesso')            as sucessos,
  count(*) filter (where status = 'erro')               as falhas,
  round(100.0 * count(*) filter (where status = 'sucesso') / nullif(count(*),0), 1) as taxa_sucesso_pct,
  round(avg(duracao_ms))                                as duracao_media_ms,
  max(iniciado_em) filter (where status = 'erro')       as ultima_falha
from execucoes
where iniciado_em >= now() - interval '24 hours'
group by fluxo_codigo, fluxo_nome
order by fluxo_codigo;

-- Indicadores diários do agente
create or replace view vw_indicadores_agente with (security_invoker = true) as
select
  date_trunc('day', criado_em at time zone 'America/Sao_Paulo')::date as dia,
  count(*)                                                    as interacoes,
  count(*) filter (where sucesso)                             as concluidas,
  count(*) filter (where not sucesso)                         as falhas,
  round(100.0 * count(*) filter (where sucesso) / nullif(count(*),0), 1)        as taxa_sucesso_pct,
  round(avg(duracao_ms))                                      as tempo_medio_ms,
  round(100.0 * count(*) filter (where citou_fonte) / nullif(count(*),0), 1)    as respostas_com_fonte_pct,
  round(100.0 * count(*) filter (where sem_informacao) / nullif(count(*),0), 1) as sem_informacao_pct,
  round(avg(avaliacao), 2)                                    as avaliacao_media,
  count(*) filter (where aprovacao = 'aprovada')              as aprovacoes,
  count(*) filter (where aprovacao = 'recusada')              as recusas
from log_agente
group by 1
order by 1 desc;

-- ---------------------------------------------------------------------
-- 7. Segurança: liga o RLS em todas as tabelas.
--    O n8n usa a chave service_role (ignora o RLS); a chave pública (anon)
--    fica sem acesso, porque nenhuma política foi criada.
-- ---------------------------------------------------------------------
alter table execucoes           enable row level security;
alter table status_fornecedores enable row level security;
alter table incidentes          enable row level security;
alter table log_agente          enable row level security;
alter table kb_documentos       enable row level security;
alter table kb_incidentes       enable row level security;

-- ---------------------------------------------------------------------
-- 8. Permissões para a chave secreta (papel service_role), usada pelo n8n.
--    Em projetos novos do Supabase, tabelas criadas por SQL não recebem
--    essas permissões automaticamente. Nada é liberado para a chave pública.
-- ---------------------------------------------------------------------
grant usage on schema public to service_role;
grant all on all tables in schema public to service_role;
grant all on all sequences in schema public to service_role;
grant execute on all functions in schema public to service_role;
