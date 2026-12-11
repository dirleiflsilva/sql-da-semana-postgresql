-- Compara todas as colunas e a multiplicidade, incluindo a mudança da tarefa 3.
DO $validacao$
BEGIN
    IF EXISTS (
        WITH esperado AS (
            SELECT n AS tarefa_id, 1 + ((n - 1) % 10) AS empresa_id,
                   CASE WHEN n <= 1000 AND n <> 3 THEN 'pendente'
                        ELSE 'concluida' END AS situacao,
                   TIMESTAMP '2026-12-01 00:00:00' + n * INTERVAL '1 minute' AS criada_em,
                   'Tarefa sintética ' || n AS descricao
            FROM generate_series(1, 100000) AS g(n)
        )
        (SELECT * FROM sql_semana_20.tarefas EXCEPT ALL SELECT * FROM esperado)
        UNION ALL
        (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_20.tarefas)
    ) THEN
        RAISE EXCEPTION 'Massa divergente: tarefas';
    END IF;
    RAISE NOTICE 'OK: massa completa e atualização da tarefa 3';
END
$validacao$;

SELECT pg_temp.ep20_conferir(
    'SELECT * FROM ep20_fila_empresa_3 ORDER BY criada_em, tarefa_id',
    ARRAY[13,23,33,43,53,63,73,83,93,103]);
SELECT pg_temp.ep20_conferir(
    'SELECT * FROM ep20_fila_empresa_7 ORDER BY criada_em, tarefa_id',
    ARRAY[7,17,27,37,47,57,67,77,87,97]);
SELECT pg_temp.ep20_conferir(
    'SELECT * FROM ep20_fila_por_id ORDER BY tarefa_id',
    ARRAY[13,23,33,43,53,63,73,83,93,103]);
SELECT pg_temp.ep20_conferir(
    'SELECT * FROM ep20_concluidas ORDER BY criada_em, tarefa_id',
    ARRAY[3,1003,1013,1023,1033,1043,1053,1063,1073,1083]);

DO $validacao$
DECLARE
    estado text;
    indice regclass;
BEGIN
    FOREACH estado IN ARRAY ARRAY['pendente', 'concluida'] LOOP
        indice := CASE estado
            WHEN 'pendente' THEN 'sql_semana_20.tarefas_pendentes_empresa_criacao_idx'::regclass
            ELSE 'sql_semana_20.tarefas_concluidas_empresa_criacao_idx'::regclass END;
        IF NOT EXISTS (
            SELECT 1 FROM pg_index AS i
            JOIN pg_class AS c ON c.oid = i.indexrelid
            JOIN pg_am AS a ON a.oid = c.relam
            WHERE i.indexrelid = indice
              AND i.indrelid = 'sql_semana_20.tarefas'::regclass
              AND i.indisvalid AND i.indisready AND a.amname = 'btree'
              AND i.indnkeyatts = 3 AND i.indnatts = 3
              AND pg_get_indexdef(indice, 1, true) = 'empresa_id'
              AND pg_get_indexdef(indice, 2, true) = 'criada_em'
              AND pg_get_indexdef(indice, 3, true) = 'tarefa_id'
              AND pg_get_expr(i.indpred, i.indrelid) =
                  format('(situacao = %L::text)', estado)
        ) THEN
            RAISE EXCEPTION 'Índice divergente: %', indice;
        END IF;
    END LOOP;
    IF EXISTS (SELECT 1 FROM pg_prepared_statements
               WHERE name IN ('ep20_fila_pendente_por_empresa', 'ep20_fila_por_situacao')) THEN
        RAISE EXCEPTION 'Prepared statements do episódio permaneceram';
    END IF;
    RAISE NOTICE 'OK: índices parciais válidos e prepared statements desalocados';
END
$validacao$;

ROLLBACK;

DO $validacao$
BEGIN
    IF to_regnamespace('sql_semana_20') IS NOT NULL
       OR to_regclass('pg_temp.ep20_fila_empresa_3') IS NOT NULL
       OR to_regclass('pg_temp.ep20_fila_empresa_7') IS NOT NULL
       OR to_regclass('pg_temp.ep20_fila_por_id') IS NOT NULL
       OR to_regclass('pg_temp.ep20_concluidas') IS NOT NULL
       OR to_regprocedure('pg_temp.ep20_conferir(text,integer[])') IS NOT NULL THEN
        RAISE EXCEPTION 'Objetos permaneceram após ROLLBACK';
    END IF;
    RAISE NOTICE 'OK: ROLLBACK removeu os objetos do exercício';
    RAISE NOTICE 'Validação do episódio 20 concluída com sucesso.';
END
$validacao$;
