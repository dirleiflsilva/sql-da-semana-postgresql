-- Antes de executar, escreva suas hipóteses:
-- a) jsonb_path_ops altera o plano, o tamanho ou os buffers do filtro raro?
-- b) o GIN do documento atende à igualdade sobre ->> 'situacao'?
-- c) o que muda ao criar um B-tree exatamente sobre essa expressão?
-- Compare cada consulta com sua própria execução anterior.
-- Solução: substitua apenas os índices criados por este laboratório.

DROP INDEX sql_semana_18.documentos_metadados_gin_idx;

CREATE INDEX documentos_metadados_path_gin_idx
    ON sql_semana_18.documentos USING gin (metadados jsonb_path_ops);

EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados @> '{"eventos":[{"tipo":"cancelamento"}]}'::jsonb;

-- Repetição; páginas já podem estar em cache.
EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados @> '{"eventos":[{"tipo":"cancelamento"}]}'::jsonb;

SELECT pg_size_pretty(
    pg_relation_size('sql_semana_18.documentos_metadados_path_gin_idx'::regclass)
) AS tamanho_gin_path;

SELECT pg_temp.validar_resultados_18('GIN jsonb_path_ops');

EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados ->> 'situacao' = 'cancelado';

-- Repetição; páginas já podem estar em cache.
EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados ->> 'situacao' = 'cancelado';

DROP INDEX sql_semana_18.documentos_metadados_path_gin_idx;

CREATE INDEX documentos_situacao_btree_idx
    ON sql_semana_18.documentos ((metadados ->> 'situacao'));

ANALYZE sql_semana_18.documentos;

EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados ->> 'situacao' = 'cancelado';

-- Repetição; páginas já podem estar em cache.
EXPLAIN (ANALYZE, BUFFERS)
SELECT documento_id
FROM sql_semana_18.documentos
WHERE metadados ->> 'situacao' = 'cancelado';

SELECT pg_size_pretty(
    pg_relation_size('sql_semana_18.documentos_situacao_btree_idx'::regclass)
) AS tamanho_btree;

SELECT pg_temp.validar_resultados_18('B-tree por expressão');
