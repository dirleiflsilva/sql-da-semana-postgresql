INSERT INTO sql_semana_20.tarefas
    (tarefa_id, empresa_id, situacao, criada_em, descricao)
SELECT n,
       1 + ((n - 1) % 10),
       CASE WHEN n <= 1000 THEN 'pendente' ELSE 'concluida' END,
       TIMESTAMP '2026-12-01 00:00:00' + n * INTERVAL '1 minute',
       'Tarefa sintética ' || n
FROM generate_series(1, 100000) AS g(n);

ANALYZE sql_semana_20.tarefas;

-- Esperado: 99.000 concluídas e 1.000 pendentes; 100 pendências por empresa.
SELECT situacao, count(*) AS quantidade
FROM sql_semana_20.tarefas
GROUP BY situacao ORDER BY situacao;

SELECT empresa_id, count(*) AS pendencias
FROM sql_semana_20.tarefas
WHERE situacao = 'pendente'
GROUP BY empresa_id ORDER BY empresa_id;

-- Usada nas etapas seguintes para validar as consultas realmente executadas.
CREATE FUNCTION pg_temp.ep20_conferir(consulta text, esperado integer[])
RETURNS void LANGUAGE plpgsql AS $funcao$
DECLARE
    linha record;
    obtido integer[] := ARRAY[]::integer[];
BEGIN
    FOR linha IN EXECUTE consulta LOOP
        obtido := array_append(obtido, linha.tarefa_id);
    END LOOP;
    IF obtido IS DISTINCT FROM esperado THEN
        RAISE EXCEPTION 'Resultado divergente: %, esperado %; consulta %',
            obtido, esperado, consulta;
    END IF;
    RAISE NOTICE 'OK: resultado ordenado %', obtido;
END
$funcao$;

-- A view preserva a definição da consulta durante todo o laboratório.
CREATE TEMP VIEW ep20_fila_empresa_3 AS
SELECT tarefa_id, empresa_id, criada_em, descricao
FROM sql_semana_20.tarefas
WHERE situacao = 'pendente' AND empresa_id = 3
ORDER BY criada_em, tarefa_id
LIMIT 10;
