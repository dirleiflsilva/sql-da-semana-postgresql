-- Continua a transação aberta em 01-tabelas.sql.
INSERT INTO sql_semana_18.documentos (documento_id, metadados)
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
FROM generate_series(1, 100000) AS g(n);

ANALYZE sql_semana_18.documentos;

SELECT
    count(*) AS total,
    count(*) FILTER (
        WHERE metadados @> '{"eventos":[{"tipo":"cancelamento"}]}'::jsonb
    ) AS com_cancelamento,
    count(*) FILTER (
        WHERE metadados @> '{"situacao":"autorizado"}'::jsonb
    ) AS autorizados
FROM sql_semana_18.documentos;

-- Confere os IDs dos três filtros em cada etapa, sem exigir um plano específico.
CREATE FUNCTION pg_temp.validar_resultados_18(etapa text) RETURNS void
LANGUAGE plpgsql AS $validacao$
DECLARE
    raros integer[];
    comuns integer[];
BEGIN
    SELECT array_agg(n ORDER BY n) INTO raros
    FROM generate_series(1000, 100000, 1000) AS g(n);
    SELECT array_agg(n ORDER BY n) INTO comuns
    FROM generate_series(1, 100000) AS g(n) WHERE n % 1000 <> 0;

    IF (SELECT array_agg(documento_id ORDER BY documento_id)
        FROM sql_semana_18.documentos
        WHERE metadados @> '{"eventos":[{"tipo":"cancelamento"}]}'::jsonb)
        IS DISTINCT FROM raros
       OR (SELECT array_agg(documento_id ORDER BY documento_id)
           FROM sql_semana_18.documentos
           WHERE metadados ->> 'situacao' = 'cancelado') IS DISTINCT FROM raros
       OR (SELECT array_agg(documento_id ORDER BY documento_id)
           FROM sql_semana_18.documentos
           WHERE metadados @> '{"situacao":"autorizado"}'::jsonb)
           IS DISTINCT FROM comuns THEN
        RAISE EXCEPTION '%: IDs ou cardinalidades divergentes', etapa;
    END IF;
    RAISE NOTICE 'OK (%): 100 cancelamentos, 100 cancelados e 99.900 autorizados; IDs conferidos', etapa;
END
$validacao$;

SELECT pg_temp.validar_resultados_18('sem índice secundário');
