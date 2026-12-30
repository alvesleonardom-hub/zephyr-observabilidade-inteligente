-- =====================================================================
-- Zephyr Tecnologia — Script 4: função de consulta das execuções
-- Usada pela ferramenta MCP "consultar_execucoes". Devolve, em JSON,
-- o resumo por fluxo e as últimas falhas de uma janela de tempo.
-- =====================================================================

create or replace function resumo_execucoes(p_fluxo text default null, p_horas int default 24)
returns json
language sql
stable
as $$
  with parametros as (
    select upper(nullif(trim(p_fluxo), '')) as fluxo,
           least(greatest(coalesce(p_horas, 24), 1), 336) as horas   -- entre 1 hora e 14 dias
  ),
  janela as (
    select e.*
    from execucoes e, parametros p
    where e.iniciado_em >= now() - make_interval(hours => p.horas)
      and (p.fluxo is null or e.fluxo_codigo = p.fluxo)
  )
  select json_build_object(
    'consultado_em', to_char(now() at time zone 'America/Sao_Paulo', 'DD/MM/YYYY HH24:MI'),
    'janela_horas',  (select horas from parametros),
    'fluxo_filtrado', coalesce((select fluxo from parametros), 'todos'),
    'resumo_por_fluxo', (
      select coalesce(json_agg(r order by r.fluxo_codigo), '[]'::json) from (
        select fluxo_codigo, fluxo_nome,
               count(*)                                   as execucoes,
               count(*) filter (where status = 'sucesso') as sucessos,
               count(*) filter (where status = 'erro')    as falhas,
               round(100.0 * count(*) filter (where status = 'sucesso') / count(*), 1) as taxa_sucesso_pct,
               round(avg(duracao_ms))                     as duracao_media_ms,
               to_char(max(iniciado_em) filter (where status = 'sucesso') at time zone 'America/Sao_Paulo', 'DD/MM HH24:MI') as ultimo_sucesso,
               to_char(max(iniciado_em) filter (where status = 'erro')    at time zone 'America/Sao_Paulo', 'DD/MM HH24:MI') as ultima_falha
        from janela
        group by fluxo_codigo, fluxo_nome
      ) r
    ),
    'ultimas_falhas', (
      select coalesce(json_agg(f), '[]'::json) from (
        select fluxo_codigo, cliente, fornecedor, codigo_erro, mensagem,
               to_char(iniciado_em at time zone 'America/Sao_Paulo', 'DD/MM HH24:MI') as horario
        from janela
        where status = 'erro'
        order by iniciado_em desc
        limit 15
      ) f
    )
  );
$$;

-- Só a chave secreta (n8n) pode executar a função. A chave pública não.
revoke execute on function resumo_execucoes(text, int) from public, anon, authenticated;
grant  execute on function resumo_execucoes(text, int) to service_role;
