-- Antes do índice: observe leitura, filtro, Sort e buffers.
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ep20_fila_empresa_3 ORDER BY criada_em, tarefa_id;

SELECT * FROM ep20_fila_empresa_3 ORDER BY criada_em, tarefa_id;
SELECT pg_temp.ep20_conferir(
    'SELECT * FROM ep20_fila_empresa_3 ORDER BY criada_em, tarefa_id',
    ARRAY[3,13,23,33,43,53,63,73,83,93]);

-- O predicado escolhe as linhas; as chaves organizam busca e ordenação.
CREATE INDEX tarefas_pendentes_empresa_criacao_idx
    ON sql_semana_20.tarefas (empresa_id, criada_em, tarefa_id)
    WHERE situacao = 'pendente';

ANALYZE sql_semana_20.tarefas;

-- Mesma consulta: procure o índice parcial e a ausência de Sort.
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ep20_fila_empresa_3 ORDER BY criada_em, tarefa_id;

SELECT pg_temp.ep20_conferir(
    'SELECT * FROM ep20_fila_empresa_3 ORDER BY criada_em, tarefa_id',
    ARRAY[3,13,23,33,43,53,63,73,83,93]);

-- Ambas admitem concluídas, ausentes do índice parcial.
EXPLAIN
SELECT tarefa_id, empresa_id, criada_em, descricao
FROM sql_semana_20.tarefas
WHERE empresa_id = 3
ORDER BY criada_em, tarefa_id LIMIT 10;

EXPLAIN
SELECT tarefa_id, empresa_id, criada_em, descricao
FROM sql_semana_20.tarefas
WHERE situacao IN ('pendente', 'concluida') AND empresa_id = 3
ORDER BY criada_em, tarefa_id LIMIT 10;

SET LOCAL plan_cache_mode = force_generic_plan;

PREPARE ep20_fila_pendente_por_empresa(integer) AS
SELECT tarefa_id, empresa_id, criada_em, descricao
FROM sql_semana_20.tarefas
WHERE situacao = 'pendente' AND empresa_id = $1
ORDER BY criada_em, tarefa_id LIMIT 10;

PREPARE ep20_fila_por_situacao(text, integer) AS
SELECT tarefa_id, empresa_id, criada_em, descricao
FROM sql_semana_20.tarefas
WHERE situacao = $1 AND empresa_id = $2
ORDER BY criada_em, tarefa_id LIMIT 10;

-- O literal preserva o predicado no plano genérico; o parâmetro não o garante.
EXPLAIN EXECUTE ep20_fila_pendente_por_empresa(3);
EXPLAIN EXECUTE ep20_fila_por_situacao('pendente', 3);

SELECT pg_temp.ep20_conferir('EXECUTE ep20_fila_pendente_por_empresa(3)',
    ARRAY[3,13,23,33,43,53,63,73,83,93]);
SELECT pg_temp.ep20_conferir('EXECUTE ep20_fila_por_situacao(''pendente'', 3)',
    ARRAY[3,13,23,33,43,53,63,73,83,93]);
SELECT pg_temp.ep20_conferir('EXECUTE ep20_fila_por_situacao(''concluida'', 3)',
    ARRAY[1003,1013,1023,1033,1043,1053,1063,1073,1083,1093]);

SET LOCAL plan_cache_mode = force_custom_plan;
EXPLAIN EXECUTE ep20_fila_por_situacao('pendente', 3);
SELECT pg_temp.ep20_conferir('EXECUTE ep20_fila_por_situacao(''pendente'', 3)',
    ARRAY[3,13,23,33,43,53,63,73,83,93]);

-- Prepared statements são da sessão: desaloque explicitamente antes do rollback.
DEALLOCATE ep20_fila_pendente_por_empresa;
DEALLOCATE ep20_fila_por_situacao;
SET LOCAL plan_cache_mode = auto;

UPDATE sql_semana_20.tarefas SET situacao = 'concluida' WHERE tarefa_id = 3;

SELECT * FROM ep20_fila_empresa_3 ORDER BY criada_em, tarefa_id;
SELECT pg_temp.ep20_conferir(
    'SELECT * FROM ep20_fila_empresa_3 ORDER BY criada_em, tarefa_id',
    ARRAY[13,23,33,43,53,63,73,83,93,103]);
