-- Execute depois de 01 a 04 na mesma conexão; encerra o laboratório.
DO $validacao$
DECLARE
    plano json;
BEGIN
    -- Compara a massa completa nas duas direções, incluindo duplicatas.
    IF EXISTS (
        WITH esperado AS (
            SELECT n AS pedido_id,
                   CASE WHEN n % 1000 = 0 THEN 'pendente' ELSE 'aprovado' END AS situacao,
                   (10 + n % 500)::numeric(12, 2) AS valor_total
            FROM generate_series(1, 100000) AS g(n)
        )
        (SELECT * FROM sql_semana_17.pedidos EXCEPT ALL SELECT * FROM esperado)
        UNION ALL
        (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_17.pedidos)
    ) THEN
        RAISE EXCEPTION 'Massa divergente: IDs, situações, valores ou cardinalidade';
    END IF;
    RAISE NOTICE 'OK: massa completa de 100.000 pedidos';

    IF (SELECT count(*) FROM sql_semana_17.pedidos WHERE situacao = 'pendente') <> 100
       OR (SELECT count(*) FROM sql_semana_17.pedidos WHERE situacao = 'aprovado') <> 99900 THEN
        RAISE EXCEPTION 'Distribuição divergente';
    END IF;
    RAISE NOTICE 'OK: 100 pendentes e 99.900 aprovados';

    IF (SELECT linhas FROM resultado_antes) IS DISTINCT FROM ARRAY(
        SELECT ROW(n, 10.00::numeric(12, 2))::text
        FROM generate_series(1000, 100000, 1000) AS g(n)
        ORDER BY n
    ) OR (SELECT linhas FROM resultado_antes) IS DISTINCT FROM ARRAY(
        SELECT ROW(pedido_id, valor_total)::text
        FROM sql_semana_17.pedidos
        WHERE situacao = 'pendente'
        ORDER BY pedido_id
    ) THEN
        RAISE EXCEPTION 'Pendentes: resultado ou ordenação divergente antes/depois';
    END IF;
    RAISE NOTICE 'OK: mesmos 100 pedidos, valores e ordem antes/depois do índice';

    IF to_regclass('sql_semana_17.pedidos_situacao_idx') IS NULL
       OR to_regclass('sql_semana_17.pedidos_situacao_pedido_idx') IS NOT NULL THEN
        RAISE EXCEPTION 'Índices não foram restaurados após o desafio';
    END IF;
    RAISE NOTICE 'OK: desafio revertido e índice simples restaurado';

    -- Verifica a cardinalidade executada sem fixar nó, custo ou tempo.
    EXECUTE 'EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
        SELECT pedido_id, valor_total FROM sql_semana_17.pedidos
        WHERE situacao = ''pendente'' ORDER BY pedido_id' INTO plano;
    IF (plano->0->'Plan'->>'Actual Rows')::bigint IS DISTINCT FROM 100
       OR (plano->0->'Plan'->>'Actual Loops')::bigint IS DISTINCT FROM 1 THEN
        RAISE EXCEPTION 'Plano executado: cardinalidade divergente';
    END IF;
    RAISE NOTICE 'OK: plano executado entrega 100 linhas em um loop';
END
$validacao$;

-- Desfaz schema, dados, índices e objeto temporário criados no roteiro.
ROLLBACK;

DO $validacao$
BEGIN
    IF to_regnamespace('sql_semana_17') IS NOT NULL THEN
        RAISE EXCEPTION 'Schema permaneceu após ROLLBACK';
    END IF;
    RAISE NOTICE 'OK: ROLLBACK removeu o schema do episódio';
    RAISE NOTICE 'Validação do episódio 17 concluída com sucesso.';
END
$validacao$;
