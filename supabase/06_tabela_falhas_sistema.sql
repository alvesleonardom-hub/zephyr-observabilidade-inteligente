-- =====================================================================
-- Zephyr Tecnologia — Script 6: registro de falhas dos próprios workflows
-- Alimentada pelo workflow "06 - Captura de Erros" (Error Trigger).
-- =====================================================================

create table if not exists falhas_sistema (
  id           bigserial primary key,
  ocorrido_em  timestamptz not null default now(),
  workflow     text not null,
  no_com_erro  text,
  mensagem     text,
  execucao_id  text,
  execucao_url text,
  modo         text
);
create index if not exists idx_falhas_sistema_data on falhas_sistema (ocorrido_em desc);

alter table falhas_sistema enable row level security;
grant all on falhas_sistema to service_role;
grant usage, select on sequence falhas_sistema_id_seq to service_role;

-- Indicadores gerais do sistema nos últimos 7 dias (agente + falhas dos workflows)
create or replace view vw_indicadores_sistema with (security_invoker = true) as
select
  (select count(*) from log_agente where criado_em >= now() - interval '7 days')                         as interacoes_7d,
  (select round(100.0 * avg(case when sucesso then 1 else 0 end), 1)
     from log_agente where criado_em >= now() - interval '7 days')                                      as taxa_sucesso_agente_pct,
  (select round(avg(duracao_ms)) from log_agente
     where sucesso and criado_em >= now() - interval '7 days')                                          as tempo_medio_resposta_ms,
  (select round(100.0 * avg(case when citou_fonte then 1 else 0 end), 1)
     from log_agente where sucesso and criado_em >= now() - interval '7 days')                          as respostas_com_fonte_pct,
  (select round(100.0 * avg(case when sem_informacao then 1 else 0 end), 1)
     from log_agente where sucesso and criado_em >= now() - interval '7 days')                          as sem_informacao_pct,
  (select count(*) from log_agente where origem = 'alerta' and criado_em >= now() - interval '7 days')    as alertas_analisados_7d,
  (select count(*) from log_agente where aprovacao = 'aprovada' and criado_em >= now() - interval '7 days') as aprovacoes_7d,
  (select count(*) from log_agente where aprovacao = 'recusada' and criado_em >= now() - interval '7 days') as recusas_7d,
  (select count(*) from falhas_sistema where ocorrido_em >= now() - interval '7 days')                   as falhas_workflows_7d;

grant select on vw_indicadores_sistema to service_role;

notify pgrst, 'reload schema';
