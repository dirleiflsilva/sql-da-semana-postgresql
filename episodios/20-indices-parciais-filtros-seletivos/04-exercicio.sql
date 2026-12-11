-- Tente resolver as três propostas antes de executar os gabaritos.

-- 1. Troque a empresa por 7: a atualização da tarefa 3 não a afeta.
CREATE TEMP VIEW ep20_fila_empresa_7 AS
SELECT tarefa_id, empresa_id, criada_em, descricao
FROM sql_semana_20.tarefas
WHERE situacao = 'pendente' AND empresa_id = 7
ORDER BY criada_em, tarefa_id LIMIT 10;

SELECT * FROM ep20_fila_empresa_7 ORDER BY criada_em, tarefa_id;
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ep20_fila_empresa_7 ORDER BY criada_em, tarefa_id;

-- 2. Ordene apenas pelo ID. A ordem observada dos dados não é garantia
-- de que (empresa_id, criada_em, tarefa_id) entregue essa ordenação.
CREATE TEMP VIEW ep20_fila_por_id AS
SELECT tarefa_id, empresa_id, criada_em, descricao
FROM sql_semana_20.tarefas
WHERE situacao = 'pendente' AND empresa_id = 3
ORDER BY tarefa_id LIMIT 10;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ep20_fila_por_id ORDER BY tarefa_id;

-- 3. Candidato para as dez concluídas mais antigas da empresa 3.
-- Primeiro observe o plano com apenas o índice das pendentes.
CREATE TEMP VIEW ep20_concluidas AS
SELECT tarefa_id, empresa_id, criada_em, descricao
FROM sql_semana_20.tarefas
WHERE situacao = 'concluida' AND empresa_id = 3
ORDER BY criada_em, tarefa_id LIMIT 10;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ep20_concluidas ORDER BY criada_em, tarefa_id;

-- Este subconjunto contém quase toda a tabela: avalie o custo de manutenção
-- e a frequência da consulta antes de adotar outro índice na aplicação.
CREATE INDEX tarefas_concluidas_empresa_criacao_idx
    ON sql_semana_20.tarefas (empresa_id, criada_em, tarefa_id)
    WHERE situacao = 'concluida';
ANALYZE sql_semana_20.tarefas;

EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ep20_concluidas ORDER BY criada_em, tarefa_id;

SELECT indexrelname, pg_size_pretty(pg_relation_size(indexrelid)) AS tamanho
FROM pg_stat_all_indexes
WHERE schemaname = 'sql_semana_20'
ORDER BY indexrelname;
