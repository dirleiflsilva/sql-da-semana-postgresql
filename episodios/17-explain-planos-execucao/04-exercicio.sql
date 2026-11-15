-- Desafio: escreva sua hipótese antes de executar a solução abaixo.
-- Um índice (situacao, pedido_id) pode atender filtro e ordenação?
-- Compare nós, Index Cond, Sort, buffers e resultados com 03-consultas.sql.
-- Não force enable_seqscan nem conclua ganho estável por um único tempo.

SAVEPOINT exercicio;

-- Solução: retire só o índice simples para observar a alternativa composta.
DROP INDEX sql_semana_17.pedidos_situacao_idx;
CREATE INDEX pedidos_situacao_pedido_idx
    ON sql_semana_17.pedidos (situacao, pedido_id);

EXPLAIN (ANALYZE, BUFFERS)
SELECT pedido_id, valor_total
FROM sql_semana_17.pedidos
WHERE situacao = 'pendente'
ORDER BY pedido_id;

-- Confere valores, cardinalidade e ordem com o resultado anterior ao índice.
DO $validacao$
BEGIN
    IF (SELECT linhas FROM resultado_antes) IS DISTINCT FROM ARRAY(
        SELECT ROW(pedido_id, valor_total)::text
        FROM sql_semana_17.pedidos
        WHERE situacao = 'pendente'
        ORDER BY pedido_id
    ) THEN
        RAISE EXCEPTION 'Índice composto: resultado ou ordenação divergente';
    END IF;
    RAISE NOTICE 'OK: índice composto preserva resultado e ordenação';
END
$validacao$;

-- Restaura o índice simples e mantém a transação principal aberta.
ROLLBACK TO SAVEPOINT exercicio;
RELEASE SAVEPOINT exercicio;
