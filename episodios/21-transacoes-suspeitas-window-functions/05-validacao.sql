-- Execute após 01 a 04 na mesma conexão. Comparações preservam multiplicidade.
CREATE FUNCTION pg_temp.ep21_conferir(nome text, correto boolean)
RETURNS void LANGUAGE plpgsql AS $funcao$
BEGIN
    IF correto IS DISTINCT FROM true THEN
        RAISE EXCEPTION 'Validação divergente: %', nome;
    END IF;
    RAISE NOTICE 'OK: %', nome;
END
$funcao$;

WITH esperado (transacao_id, conta_id, ocorrida_em, valor, situacao) AS (VALUES
    (101, 1, TIMESTAMPTZ '2026-12-16 23:59:30-03',        100.00, 'aprovada'),
    (102, 1, TIMESTAMPTZ '2026-12-17 00:00:00-03',        100.00, 'aprovada'),
    (103, 1, TIMESTAMPTZ '2026-12-17 00:01:01-03',        100.00, 'aprovada'),
    (201, 2, TIMESTAMPTZ '2026-12-17 10:00:00-03',        900.00, 'aprovada'),
    (202, 2, TIMESTAMPTZ '2026-12-17 10:02:00-03',       1000.00, 'aprovada'),
    (203, 2, TIMESTAMPTZ '2026-12-17 10:05:00-03',       1100.00, 'aprovada'),
    (204, 2, TIMESTAMPTZ '2026-12-17 10:05:00.000001-03',  50.00, 'aprovada'),
    (301, 3, TIMESTAMPTZ '2026-12-17 11:00:00-03',       1000.00, 'aprovada'),
    (302, 3, TIMESTAMPTZ '2026-12-17 11:04:00-03',       1000.00, 'aprovada'),
    (303, 3, TIMESTAMPTZ '2026-12-17 11:04:00-03',       1000.00, 'aprovada'),
    (401, 4, TIMESTAMPTZ '2026-12-17 12:00:00-03',        100.00, 'aprovada'),
    (402, 4, TIMESTAMPTZ '2026-12-17 12:00:30-03',        100.00, 'cancelada'),
    (403, 4, TIMESTAMPTZ '2026-12-17 12:01:00-03',        100.00, 'aprovada'),
    (404, 4, TIMESTAMPTZ '2026-12-17 12:02:01-03',        100.00, 'aprovada'),
    (501, 5, TIMESTAMPTZ '2026-12-17 12:00:00-03',       1000.00, 'aprovada'),
    (601, 6, TIMESTAMPTZ '2026-12-17 13:00:00-03',        900.00, 'aprovada'),
    (602, 6, TIMESTAMPTZ '2026-12-17 13:02:00-03',        900.00, 'aprovada'),
    (603, 6, TIMESTAMPTZ '2026-12-17 13:04:00-03',        900.00, 'aprovada'),
    (701, 7, TIMESTAMPTZ '2026-12-17 23:59:30-03',         50.00, 'aprovada'),
    (702, 7, TIMESTAMPTZ '2026-12-18 00:00:00-03',         50.00, 'aprovada')
)
SELECT pg_temp.ep21_conferir('massa completa de transações', NOT EXISTS (
    (SELECT * FROM sql_semana_21.transacoes EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_21.transacoes)
));

WITH esperado (transacao_id, conta_id, ocorrida_em, valor, quantidade_5min,
               total_5min, repeticao_rapida, concentracao_5min) AS (VALUES
    (102, 1, TIMESTAMPTZ '2026-12-17 00:00:00-03', 100.00, 2::bigint, 200.00, true, false),
    (203, 2, TIMESTAMPTZ '2026-12-17 10:05:00-03', 1100.00, 3, 3000.00, false, true),
    (302, 3, TIMESTAMPTZ '2026-12-17 11:04:00-03', 1000.00, 3, 3000.00, false, true),
    (303, 3, TIMESTAMPTZ '2026-12-17 11:04:00-03', 1000.00, 3, 3000.00, true, true),
    (403, 4, TIMESTAMPTZ '2026-12-17 12:01:00-03', 100.00, 2, 200.00, true, false)
)
SELECT pg_temp.ep21_conferir('cinco alertas completos', NOT EXISTS (
    (SELECT * FROM ep21_alertas EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM ep21_alertas)
));

-- Oráculo independente: compara TODAS as aprovações do dia, inclusive sem alerta.
-- O predecessor usa a tupla (instante, ID); o agregado usa somente o instante.
WITH referencia AS (
    SELECT t.transacao_id, t.conta_id, t.ocorrida_em, t.valor,
           p.ocorrida_em AS instante_anterior, p.valor AS valor_anterior,
           a.quantidade_5min, a.total_5min,
           coalesce(t.valor = p.valor AND t.ocorrida_em - p.ocorrida_em
                    <= INTERVAL '60 seconds', false) AS repeticao_rapida,
           a.quantidade_5min >= 3 AND a.total_5min >= 3000 AS concentracao_5min
    FROM sql_semana_21.transacoes AS t
    LEFT JOIN LATERAL (
        SELECT x.ocorrida_em, x.valor
        FROM sql_semana_21.transacoes AS x
        WHERE x.situacao = 'aprovada' AND x.conta_id = t.conta_id
          AND (x.ocorrida_em, x.transacao_id) < (t.ocorrida_em, t.transacao_id)
        ORDER BY x.ocorrida_em DESC, x.transacao_id DESC LIMIT 1
    ) AS p ON true
    CROSS JOIN LATERAL (
        SELECT count(*) AS quantidade_5min, sum(x.valor) AS total_5min
        FROM sql_semana_21.transacoes AS x
        WHERE x.situacao = 'aprovada' AND x.conta_id = t.conta_id
          AND x.ocorrida_em BETWEEN t.ocorrida_em - INTERVAL '5 minutes' AND t.ocorrida_em
    ) AS a
    WHERE t.situacao = 'aprovada'
      AND t.ocorrida_em >= TIMESTAMPTZ '2026-12-17 00:00:00-03'
      AND t.ocorrida_em < TIMESTAMPTZ '2026-12-18 00:00:00-03'
), resultado AS (
    SELECT * FROM sql_semana_21.indicadores
    WHERE ocorrida_em >= TIMESTAMPTZ '2026-12-17 00:00:00-03'
)
SELECT pg_temp.ep21_conferir('indicadores versus consulta sem funções de janela', NOT EXISTS (
    (SELECT * FROM resultado EXCEPT ALL SELECT * FROM referencia)
    UNION ALL
    (SELECT * FROM referencia EXCEPT ALL SELECT * FROM resultado)
));

SELECT pg_temp.ep21_conferir('contexto anterior à meia-noite', (SELECT instante_anterior = TIMESTAMPTZ '2026-12-16 23:59:30-03' AND repeticao_rapida FROM sql_semana_21.indicadores WHERE transacao_id = 102));

SELECT pg_temp.ep21_conferir('limite fechado de cinco minutos', (SELECT quantidade_5min = 3 AND total_5min = 3000 AND concentracao_5min FROM sql_semana_21.indicadores WHERE transacao_id = 203));

SELECT pg_temp.ep21_conferir('um microssegundo após o limite', (SELECT quantidade_5min = 3 AND total_5min = 2150 AND NOT concentracao_5min FROM sql_semana_21.indicadores WHERE transacao_id = 204));

SELECT pg_temp.ep21_conferir('pares simultâneos e sequência por ID', (SELECT count(*) = 2 AND bool_and(quantidade_5min = 3 AND total_5min = 3000 AND concentracao_5min AND repeticao_rapida = (transacao_id = 303)) FROM sql_semana_21.indicadores WHERE transacao_id IN (302,303)));

SELECT pg_temp.ep21_conferir('cancelamento e fronteiras de 60 e 61 segundos', (SELECT NOT EXISTS (SELECT 1 FROM sql_semana_21.indicadores WHERE transacao_id = 402) AND (SELECT repeticao_rapida FROM sql_semana_21.indicadores WHERE transacao_id = 403) AND (SELECT NOT repeticao_rapida FROM sql_semana_21.indicadores WHERE transacao_id = 404)));

SELECT pg_temp.ep21_conferir('isolamento de contas e primeira aprovação', (SELECT instante_anterior IS NULL AND valor_anterior IS NULL AND quantidade_5min = 1 AND NOT repeticao_rapida AND NOT concentracao_5min FROM sql_semana_21.indicadores WHERE transacao_id = 501));

SELECT pg_temp.ep21_conferir('quantidade sozinha não basta', (SELECT quantidade_5min = 3 AND total_5min = 2700 AND NOT concentracao_5min FROM sql_semana_21.indicadores WHERE transacao_id = 603));

SELECT pg_temp.ep21_conferir('limite superior exclusivo', (SELECT NOT EXISTS (SELECT 1 FROM sql_semana_21.indicadores WHERE transacao_id = 702)));

SELECT pg_temp.ep21_conferir('ep21_ambas',
    (SELECT array_agg(transacao_id ORDER BY transacao_id) FROM ep21_ambas)
    IS NOT DISTINCT FROM ARRAY[303]);

SELECT pg_temp.ep21_conferir('ep21_menos_60',
    (SELECT array_agg(transacao_id ORDER BY transacao_id) FROM ep21_menos_60)
    IS NOT DISTINCT FROM ARRAY[102,203,302,303]);

SELECT pg_temp.ep21_conferir('ep21_limite_maior',
    (SELECT array_agg(transacao_id ORDER BY transacao_id) FROM ep21_limite_maior)
    IS NOT DISTINCT FROM ARRAY[102,303,403]);

SELECT pg_temp.ep21_conferir('ep21_sem_contexto',
    (SELECT array_agg(transacao_id ORDER BY transacao_id) FROM ep21_sem_contexto)
    IS NOT DISTINCT FROM ARRAY[203,302,303,403]);

ROLLBACK;
DO $validacao$
BEGIN
    IF to_regnamespace('sql_semana_21') IS NOT NULL
       OR to_regclass('pg_temp.ep21_alertas') IS NOT NULL
       OR to_regclass('pg_temp.ep21_ambas') IS NOT NULL
       OR to_regclass('pg_temp.ep21_menos_60') IS NOT NULL
       OR to_regclass('pg_temp.ep21_limite_maior') IS NOT NULL
       OR to_regclass('pg_temp.ep21_indicadores_sem_contexto') IS NOT NULL
       OR to_regclass('pg_temp.ep21_sem_contexto') IS NOT NULL
       OR to_regprocedure('pg_temp.ep21_conferir(text,boolean)') IS NOT NULL THEN
        RAISE EXCEPTION 'Objetos permaneceram após ROLLBACK';
    END IF;
    RAISE NOTICE 'OK: ROLLBACK removeu os objetos do exercício';
    RAISE NOTICE 'Validação do episódio 21 concluída com sucesso (16 verificações).';
END
$validacao$;
