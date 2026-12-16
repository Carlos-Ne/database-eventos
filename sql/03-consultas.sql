-- =====================================================================
-- CONSULTAS ÚTEIS — Módulo de Eventos (PostgreSQL 18)
-- Só leitura. Rode depois do 01-ddl.sql e do 02-dml.sql.
-- Dinheiro está em centavos: (valor / 100.0)::numeric(10,2) mostra em reais.
-- =====================================================================

-- 1) Arrecadação por evento (só pedidos pagos)
SELECT e.id,
       e.nome_evento,
       e.tipo_evento,
       COUNT(p.id)                              AS pedidos_pagos,
       (COALESCE(SUM(p.valor_total), 0) / 100.0)::numeric(12,2) AS arrecadado_reais
FROM eventos e
LEFT JOIN pedidos p ON p.evento_id = e.id AND p.status_pagamento = 'PAGO'
GROUP BY e.id
ORDER BY arrecadado_reais DESC;

-- 2) Situação calculada do evento (a mesma regra da API, no fuso da Casa)
SELECT id,
       nome_evento,
       status_evento,
       CASE
         WHEN status_evento <> 'PUBLICADO' THEN status_evento::text
         WHEN now() < data_inicio          THEN 'AGENDADO'
         WHEN now() > data_fim             THEN 'ENCERRADO'
         ELSE 'ABERTO'
       END AS situacao
FROM eventos
ORDER BY id;

-- 3) Vitrine do bazar: itens à venda de eventos abertos, com a foto de capa
SELECT i.id, i.nome, (i.preco / 100.0)::numeric(10,2) AS preco_reais, i.categoria, i.quantidade_disponivel, img.url_imagem AS capa
FROM bazar_itens i
JOIN eventos e ON e.id = i.evento_id
LEFT JOIN LATERAL (
  SELECT im.url_imagem
  FROM bazar_item_imagens bi
  JOIN imagens im ON im.id = bi.imagem_id
  WHERE bi.item_id = i.id
  ORDER BY bi.ordem
  LIMIT 1
) img ON true
WHERE i.status = 'DISPONIVEL'
  AND e.status_evento = 'PUBLICADO'
  AND now() BETWEEN e.data_inicio AND e.data_fim
ORDER BY i.criado_em DESC;

-- 4) Andamento das campanhas de apadrinhamento
SELECT e.nome_evento,
       COUNT(*)                                                    AS pedidos,
       COUNT(*) FILTER (WHERE a.status = 'DISPONIVEL')             AS disponiveis,
       COUNT(*) FILTER (WHERE a.status IN ('APADRINHADO','ENTREGUE')) AS apadrinhados,
       COUNT(*) FILTER (WHERE a.status = 'ENTREGUE')               AS entregues
FROM apadrinhamento_pedidos a
JOIN eventos e ON e.id = a.evento_id
GROUP BY e.nome_evento;

-- 5) Busca de pedido escolar por tag
SELECT a.codigo, a.nome_pedido, (a.valor / 100.0)::numeric(10,2) AS valor_reais, string_agg(t.tag, ', ' ORDER BY t.tag) AS tags
FROM apadrinhamento_pedidos a
JOIN apadrinhamento_tags t ON t.apadrinhamento_pedido_id = a.id
WHERE a.id IN (SELECT apadrinhamento_pedido_id FROM apadrinhamento_tags WHERE tag = 'desenho')
GROUP BY a.id;

-- 6) Pix pendentes que já venceram (a API expira estes a cada minuto)
SELECT id, nome_completo, (valor_total / 100.0)::numeric(10,2) AS valor_reais, expira_em
FROM pedidos
WHERE status_pagamento = 'PENDENTE' AND expira_em < now();

-- 7) E-mails que falharam (para a equipe conferir)
SELECT id, pedido_id, tipo, destinatario, tentativas, ultimo_erro
FROM email_envios
WHERE status = 'FALHOU'
ORDER BY criado_em DESC;
