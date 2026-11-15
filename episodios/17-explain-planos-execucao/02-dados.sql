-- Continua a transação aberta em 01-tabelas.sql.
INSERT INTO sql_semana_17.pedidos
    (pedido_id, situacao, valor_total)
SELECT
    n,
    CASE WHEN n % 1000 = 0 THEN 'pendente' ELSE 'aprovado' END,
    (10 + n % 500)::numeric(12, 2)
FROM generate_series(1, 100000) AS g(n);

-- Coleta estatísticas; não é a opção ANALYZE do EXPLAIN.
ANALYZE sql_semana_17.pedidos;

SELECT situacao, count(*) AS quantidade
FROM sql_semana_17.pedidos
GROUP BY situacao
ORDER BY situacao;
