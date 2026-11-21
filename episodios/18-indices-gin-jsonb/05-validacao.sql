-- Execute após 01 a 04, na mesma conexão.
DO $validacao$
DECLARE
    plano json;
BEGIN
    IF EXISTS (
        WITH esperado (documento_id, metadados) AS (
            SELECT
                n,
                jsonb_build_object(
                    'referencia', 'DOC-' || n::text,
                    'origem', CASE WHEN n % 10 = 0 THEN 'arquivo' ELSE 'api' END,
                    'situacao', CASE
                        WHEN n % 1000 = 0 THEN 'cancelado'
                        ELSE 'autorizado'
                    END,
                    'emitente', jsonb_build_object(
                        'uf', CASE WHEN n % 2 = 0 THEN 'SP' ELSE 'MG' END
                    ),
                    'eventos', CASE
                        WHEN n % 1000 = 0 THEN
                            '[{"tipo":"autorizacao"},{"tipo":"cancelamento"}]'::jsonb
                        ELSE '[{"tipo":"autorizacao"}]'::jsonb
                    END
                )
            FROM generate_series(1, 100000) AS g(n)
        )
        (SELECT * FROM sql_semana_18.documentos EXCEPT ALL SELECT * FROM esperado)
        UNION ALL
        (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_18.documentos)
    ) THEN
        RAISE EXCEPTION 'Massa divergente: IDs, documentos ou cardinalidade';
    END IF;
    RAISE NOTICE 'OK: massa completa de 100.000 documentos';
    PERFORM pg_temp.validar_resultados_18('validação final');

    IF to_regclass('sql_semana_18.documentos_metadados_gin_idx') IS NOT NULL
       OR to_regclass('sql_semana_18.documentos_metadados_path_gin_idx') IS NOT NULL
       OR to_regclass('sql_semana_18.documentos_situacao_btree_idx') IS NULL THEN
        RAISE EXCEPTION 'Índices divergentes após a comparação';
    END IF;
    RAISE NOTICE 'OK: apenas o B-tree por expressão permanece como índice secundário';

    EXECUTE $sql$EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)
        SELECT documento_id FROM sql_semana_18.documentos
        WHERE metadados ->> 'situacao' = 'cancelado'$sql$ INTO plano;
    IF (plano->0->'Plan'->>'Actual Rows')::bigint IS DISTINCT FROM 100
       OR (plano->0->'Plan'->>'Actual Loops')::bigint IS DISTINCT FROM 1 THEN
        RAISE EXCEPTION 'Plano executado: cardinalidade divergente';
    END IF;
    RAISE NOTICE 'OK: plano executado entrega 100 linhas em um loop';
END
$validacao$;

-- Desfaz schema, dados, índices e função temporária criados nesta transação.
ROLLBACK;

DO $validacao$
BEGIN
    IF to_regnamespace('sql_semana_18') IS NOT NULL THEN
        RAISE EXCEPTION 'Schema permaneceu após ROLLBACK';
    END IF;
    RAISE NOTICE 'OK: ROLLBACK removeu o schema do episódio';
    RAISE NOTICE 'Validação do episódio 18 concluída com sucesso.';
END
$validacao$;
