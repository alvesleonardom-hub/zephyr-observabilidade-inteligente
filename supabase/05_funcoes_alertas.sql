-- =====================================================================
-- Zephyr Tecnologia — Script 5: funções do workflow de alertas e aprovação
-- =====================================================================

-- 1. Fluxos em situação crítica:
--    as 3 execuções mais recentes do fluxo (nas últimas 6 horas) falharam
--    e não existe incidente pendente, aberto ou recusado para ele nas últimas 24 horas.
create or replace function fluxos_criticos()
returns json
language sql
stable
as $$
  with recentes as (
    select e.*,
           row_number() over (partition by fluxo_codigo order by iniciado_em desc) as posicao
    from execucoes e
    where iniciado_em >= now() - interval '6 hours'
  ),
  ultimas3 as (
    select fluxo_codigo,
           max(fluxo_nome)                         as fluxo_nome,
           count(*)                                as execucoes,
           count(*) filter (where status = 'erro') as falhas,
           string_agg(distinct cliente, ', ')      as clientes,
           max(fornecedor)                         as fornecedor,
           (array_agg(codigo_erro order by iniciado_em desc))[1] as codigo_erro,
           (array_agg(mensagem    order by iniciado_em desc))[1] as mensagem,
           min(iniciado_em)                        as desde
    from recentes
    where posicao <= 3
    group by fluxo_codigo
  )
  select coalesce(json_agg(json_build_object(
           'fluxo_codigo',   u.fluxo_codigo,
           'fluxo_nome',     u.fluxo_nome,
           'clientes',       u.clientes,
           'fornecedor',     u.fornecedor,
           'codigo_erro',    u.codigo_erro,
           'mensagem',       u.mensagem,
           'falhas_seguidas', u.falhas,
           'falhando_desde', to_char(u.desde at time zone 'America/Sao_Paulo', 'DD/MM/YYYY HH24:MI')
         ) order by u.fluxo_codigo), '[]'::json)
  from ultimas3 u
  where u.execucoes = 3
    and u.falhas = 3
    and not exists (
      select 1 from incidentes i
      where i.fluxo = u.fluxo_codigo
        and i.status in ('aguardando_aprovacao', 'aberto', 'recusado')  -- recusa também silencia por 24 h
        and i.aberto_em >= now() - interval '24 hours'
    );
$$;

-- 2. Registra a solicitação de incidente (status "aguardando_aprovacao")
--    e gera o código INC-AAAA-NNN.
create or replace function solicitar_incidente(
  p_fluxo text, p_clientes text, p_codigo_erro text, p_gravidade text,
  p_titulo text, p_causa text, p_acao text
) returns json
language plpgsql
as $$
declare
  novo incidentes;
begin
  insert into incidentes (fluxo, clientes, codigo_erro, gravidade, titulo, causa_provavel, acao_recomendada, status)
  values (p_fluxo, p_clientes, p_codigo_erro,
          coalesce(substring(upper(coalesce(p_gravidade, '')) from 'P[1-4]'), 'P2'),  -- aceita "P1", "p1" ou "P1 — Crítica"
          p_titulo, p_causa, p_acao, 'aguardando_aprovacao')
  returning * into novo;

  update incidentes
     set codigo = 'INC-' || to_char(now(), 'YYYY') || '-' || lpad((100 + novo.id)::text, 3, '0')
   where id = novo.id
  returning * into novo;

  return row_to_json(novo);
end;
$$;

-- 3. Registra a decisão humana sobre a solicitação.
create or replace function decidir_incidente(p_codigo text, p_aprovado boolean, p_responsavel text)
returns json
language plpgsql
as $$
declare
  atualizado incidentes;
begin
  update incidentes
     set status       = case when p_aprovado then 'aberto' else 'recusado' end,
         aprovado_por = p_responsavel,
         aprovado_em  = now()
   where codigo = p_codigo
     and status = 'aguardando_aprovacao'
  returning * into atualizado;

  if atualizado.id is null then
    return json_build_object('erro', 'Solicitação não encontrada ou já decidida', 'codigo', p_codigo);
  end if;
  return row_to_json(atualizado);
end;
$$;

-- Permissões: só a chave secreta (n8n) executa estas funções.
revoke execute on function fluxos_criticos()                                          from public, anon, authenticated;
revoke execute on function solicitar_incidente(text,text,text,text,text,text,text)    from public, anon, authenticated;
revoke execute on function decidir_incidente(text, boolean, text)                     from public, anon, authenticated;
grant  execute on function fluxos_criticos()                                          to service_role;
grant  execute on function solicitar_incidente(text,text,text,text,text,text,text)    to service_role;
grant  execute on function decidir_incidente(text, boolean, text)                     to service_role;

notify pgrst, 'reload schema';
