-- =====================================================================
-- Zephyr Tecnologia — Script 3: cenário da demonstração
-- Planta as falhas "de hoje" com horários relativos ao momento em que
-- o script é executado. Pode ser rodado de novo antes de cada teste ou
-- da gravação do vídeo: ele apaga o cenário anterior e recria.
-- =====================================================================

delete from execucoes where origem_registro = 'cenario';

-- Limpa os incidentes criados nos testes do workflow de alertas,
-- para que o alerta do WF-01 volte a disparar na demonstração.
delete from incidentes;

insert into execucoes (fluxo_codigo, fluxo_nome, cliente, fornecedor, status, codigo_erro, mensagem, itens, duracao_ms, iniciado_em, origem_registro) values
-- WF-01: o token do PagaFácil venceu. Último sucesso há 7 horas; depois disso, só falhas.
('WF-01','Emissão de Boletos','Casa Ventura Materiais','PagaFácil','sucesso',null,null,28,4210, now() - interval '7 hours 2 minutes','cenario'),
('WF-01','Emissão de Boletos','Rede Aurora Farmácias','PagaFácil','erro','PGF-401','401 Unauthorized: token de API inválido ou expirado',31,820, now() - interval '6 hours 1 minute','cenario'),
('WF-01','Emissão de Boletos','Casa Ventura Materiais','PagaFácil','erro','PGF-401','401 Unauthorized: token de API inválido ou expirado',17,790, now() - interval '5 hours 3 minutes','cenario'),
('WF-01','Emissão de Boletos','Rede Aurora Farmácias','PagaFácil','erro','PGF-401','401 Unauthorized: token de API inválido ou expirado',45,805, now() - interval '4 hours 2 minutes','cenario'),
('WF-01','Emissão de Boletos','Casa Ventura Materiais','PagaFácil','erro','PGF-401','401 Unauthorized: token de API inválido ou expirado',22,812, now() - interval '3 hours 1 minute','cenario'),
('WF-01','Emissão de Boletos','Rede Aurora Farmácias','PagaFácil','erro','PGF-401','401 Unauthorized: token de API inválido ou expirado',38,798, now() - interval '2 hours 4 minutes','cenario'),
('WF-01','Emissão de Boletos','Casa Ventura Materiais','PagaFácil','erro','PGF-401','401 Unauthorized: token de API inválido ou expirado',26,801, now() - interval '1 hour 2 minutes','cenario'),

-- WF-02: NexoERP lento (fornecedor "degradado"). Falhas intermitentes.
('WF-02','Sincronização de Pedidos com ERP','Casa Ventura Materiais','NexoERP','sucesso',null,null,34,3120, now() - interval '8 hours','cenario'),
('WF-02','Sincronização de Pedidos com ERP','Ótica Lumen','NexoERP','erro','NXO-TIMEOUT','Tempo limite de 30000 ms excedido aguardando resposta da API NexoERP',12,30180, now() - interval '7 hours','cenario'),
('WF-02','Sincronização de Pedidos com ERP','Casa Ventura Materiais','NexoERP','sucesso',null,null,41,8950, now() - interval '6 hours','cenario'),
('WF-02','Sincronização de Pedidos com ERP','Ótica Lumen','NexoERP','sucesso',null,null,9,7420, now() - interval '5 hours','cenario'),
('WF-02','Sincronização de Pedidos com ERP','Casa Ventura Materiais','NexoERP','erro','NXO-TIMEOUT','Tempo limite de 30000 ms excedido aguardando resposta da API NexoERP',52,30240, now() - interval '4 hours','cenario'),
('WF-02','Sincronização de Pedidos com ERP','Ótica Lumen','NexoERP','sucesso',null,null,15,9810, now() - interval '3 hours','cenario'),
('WF-02','Sincronização de Pedidos com ERP','Casa Ventura Materiais','NexoERP','erro','NXO-TIMEOUT','Tempo limite de 30000 ms excedido aguardando resposta da API NexoERP',47,30410, now() - interval '2 hours','cenario'),
('WF-02','Sincronização de Pedidos com ERP','Ótica Lumen','NexoERP','sucesso',null,null,11,8730, now() - interval '1 hour','cenario'),

-- WF-03: funcionando normalmente.
('WF-03','Confirmação de Pedidos por WhatsApp','Ótica Lumen','ZapLink','sucesso',null,null,42,1980, now() - interval '5 hours','cenario'),
('WF-03','Confirmação de Pedidos por WhatsApp','Rede Aurora Farmácias','ZapLink','sucesso',null,null,63,2310, now() - interval '4 hours','cenario'),
('WF-03','Confirmação de Pedidos por WhatsApp','Ótica Lumen','ZapLink','sucesso',null,null,37,1875, now() - interval '3 hours','cenario'),
('WF-03','Confirmação de Pedidos por WhatsApp','Rede Aurora Farmácias','ZapLink','sucesso',null,null,58,2240, now() - interval '2 hours','cenario'),
('WF-03','Confirmação de Pedidos por WhatsApp','Ótica Lumen','ZapLink','sucesso',null,null,29,1790, now() - interval '1 hour','cenario'),

-- WF-04: uma falha sem documentação (testa a resposta "informação insuficiente").
('WF-04','Integração com Marketplace','Doce Trigo Padaria','MercaHub','sucesso',null,null,64,5120, now() - interval '9 hours','cenario'),
('WF-04','Integração com Marketplace','Doce Trigo Padaria','MercaHub','sucesso',null,null,88,6430, now() - interval '6 hours','cenario'),
('WF-04','Integração com Marketplace','Doce Trigo Padaria','MercaHub','erro','MKH-500','500 Internal Server Error: falha em estoque_sync',71,4870, now() - interval '3 hours','cenario');

-- Situação dos fornecedores no dia da demonstração
update status_fornecedores set situacao = 'operacional', mensagem = 'Todos os serviços funcionando normalmente.', atualizado_em = now() where fornecedor = 'PagaFácil';
update status_fornecedores set situacao = 'degradado',   mensagem = 'Lentidão na API de pedidos desde a madrugada. Equipe do fornecedor investigando.', atualizado_em = now() where fornecedor = 'NexoERP';
update status_fornecedores set situacao = 'operacional', mensagem = 'Todos os serviços funcionando normalmente.', atualizado_em = now() where fornecedor in ('ZapLink','MercaHub');
