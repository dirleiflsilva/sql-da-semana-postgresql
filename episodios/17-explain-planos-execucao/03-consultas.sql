-- Continua na mesma conexão. Guarde os planos antes de seguir.
-- 1. Plano estimado: não executa este SELECT. Custo não é milissegundo.
EXPLAIN
SELECT pedido_id, valor_total
FROM sql_semana_17.pedidos
WHERE situacao = 'pendente'
ORDER BY pedido_id;

-- 2. ANALYZE executa a consulta; BUFFERS mostra acessos a blocos.
-- Compare estimativas, actual rows, loops e Rows Removed by Filter.
EXPLAIN (ANALYZE, BUFFERS)
SELECT pedido_id, valor_total
FROM sql_semana_17.pedidos
WHERE situacao = 'pendente'
ORDER BY pedido_id;

-- Repetição com cache já visitado; não representa uma execução a frio.
EXPLAIN (ANALYZE, BUFFERS)
SELECT pedido_id, valor_total
FROM sql_semana_17.pedidos
WHERE situacao = 'pendente'
ORDER BY pedido_id;

-- Guarda valores E ordem do resultado sem o índice para a validação.
CREATE TEMP TABLE resultado_antes ON COMMIT DROP AS
SELECT ARRAY(
    SELECT ROW(pedido_id, valor_total)::text
    FROM sql_semana_17.pedidos
    WHERE situacao = 'pendente'
    ORDER BY pedido_id
) AS linhas;

-- 3. Uma alternativa para o filtro; a criação também aquece o cache.
CREATE INDEX pedidos_situacao_idx ON sql_semana_17.pedidos (situacao);

EXPLAIN (ANALYZE, BUFFERS)
SELECT pedido_id, valor_total
FROM sql_semana_17.pedidos
WHERE situacao = 'pendente'
ORDER BY pedido_id;

EXPLAIN (ANALYZE, BUFFERS)
SELECT pedido_id, valor_total
FROM sql_semana_17.pedidos
WHERE situacao = 'pendente'
ORDER BY pedido_id;

-- 4. Baixa seletividade: 99.900 linhas. Observe a escolha do planner.
-- Ele pode considerar a chave primária para entregar a ordenação.
EXPLAIN (ANALYZE, BUFFERS)
SELECT pedido_id, valor_total
FROM sql_semana_17.pedidos
WHERE situacao = 'aprovado'
ORDER BY pedido_id;

SELECT pedido_id, valor_total
FROM sql_semana_17.pedidos
WHERE situacao = 'pendente'
ORDER BY pedido_id;

-- Não finalize ainda: 04 e 05 continuam esta transação.
