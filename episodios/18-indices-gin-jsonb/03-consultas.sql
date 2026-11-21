-- Guarde os planos; não force enable_seqscan ou outro método de acesso.
-- ANALYZE executa os SELECTs. Cost não é tempo em milissegundos.
-- 1. Sem índice secundário: filtro raro e filtro que retorna quase tudo.
EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados @> '{"eventos":[{"tipo":"cancelamento"}]}'::jsonb;

-- Repetição; páginas já podem estar em cache.
EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados @> '{"eventos":[{"tipo":"cancelamento"}]}'::jsonb;

EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados @> '{"situacao":"autorizado"}'::jsonb;

-- Repetição; páginas já podem estar em cache.
EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados @> '{"situacao":"autorizado"}'::jsonb;

-- 2. GIN padrão (jsonb_ops); a criação também visita dados.
CREATE INDEX documentos_metadados_gin_idx
    ON sql_semana_18.documentos USING gin (metadados);

EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados @> '{"eventos":[{"tipo":"cancelamento"}]}'::jsonb;

-- Repetição; páginas já podem estar em cache.
EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados @> '{"eventos":[{"tipo":"cancelamento"}]}'::jsonb;

EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados @> '{"situacao":"autorizado"}'::jsonb;

-- Repetição; páginas já podem estar em cache.
EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados @> '{"situacao":"autorizado"}'::jsonb;

SELECT pg_size_pretty(
    pg_relation_size('sql_semana_18.documentos_metadados_gin_idx'::regclass)
) AS tamanho_gin;

SELECT pg_temp.validar_resultados_18('GIN jsonb_ops');
