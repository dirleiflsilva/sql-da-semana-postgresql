-- Execute após 01 a 04. EXCEPT ALL compara valores, NULLs e multiplicidade.
CREATE FUNCTION pg_temp.ep23_conferir(nome text, correto boolean)
RETURNS void LANGUAGE plpgsql AS $funcao$
BEGIN
    IF correto IS DISTINCT FROM true THEN
        RAISE EXCEPTION 'Validação divergente: %', nome;
    END IF;
    RAISE NOTICE 'OK: %', nome;
END
$funcao$;

WITH esperado (titulo_id, valor, situacao) AS (VALUES
    (1,  100.00, 'ativo'),
    (2,  200.00, 'ativo'),
    (3,  300.00, 'ativo'),
    (4,  150.00, 'ativo'),
    (5,  100.00, 'ativo'),
    (6,  120.00, 'cancelado'),
    (7,   80.00, 'ativo'),
    (8,   50.00, 'ativo'),
    (9,   75.00, 'ativo'),
    (10, 120.00, 'cancelado')
)
SELECT pg_temp.ep23_conferir('massa completa de titulos', NOT EXISTS (
    (SELECT * FROM sql_semana_23.titulos EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_23.titulos)
));

WITH esperado (pagamento_id, titulo_id, ocorrido_em, valor, situacao) AS (VALUES
    (101,   1, TIMESTAMPTZ '2026-12-01 10:00:00-03', 100.00, 'confirmado'),
    (102,   3, TIMESTAMPTZ '2026-12-02 10:00:00-03', 100.00, 'confirmado'),
    (103,   4, TIMESTAMPTZ '2026-12-03 10:00:00-03', 200.00, 'confirmado'),
    (104,   5, TIMESTAMPTZ '2026-12-04 10:00:00-03',  40.00, 'confirmado'),
    (105,   5, TIMESTAMPTZ '2026-12-05 10:00:00-03',  60.00, 'confirmado'),
    (106,   5, TIMESTAMPTZ '2026-12-06 10:00:00-03',  50.00, 'cancelado'),
    (107,   6, TIMESTAMPTZ '2026-12-07 10:00:00-03', 120.00, 'confirmado'),
    (108,   7, TIMESTAMPTZ '2026-12-08 10:00:00-03',  80.00, 'cancelado'),
    (109,   8, TIMESTAMPTZ '2027-01-01 00:00:00-03',  50.00, 'confirmado'),
    (110,   9, TIMESTAMPTZ '2026-11-30 23:59:59-03',  75.00, 'confirmado'),
    (111, 999, TIMESTAMPTZ '2026-12-31 23:59:59-03',  40.00, 'confirmado'),
    (112, 998, TIMESTAMPTZ '2026-12-10 10:00:00-03',  30.00, 'cancelado'),
    (113,   1, TIMESTAMPTZ '2026-12-11 10:00:00-03',  20.00, 'cancelado'),
    (114,   2, TIMESTAMPTZ '2027-01-01 00:00:00-03', 200.00, 'confirmado')
)
SELECT pg_temp.ep23_conferir('massa completa de pagamentos', NOT EXISTS (
    (SELECT * FROM sql_semana_23.pagamentos EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_23.pagamentos)
));

CREATE TEMP VIEW ep23_esperado AS
SELECT * FROM (VALUES
    (1, true, 'ativo'::text, 100.00, 1::bigint, 100.00, 0.00, 'sem_divergencia'::text),
    (2, true, 'ativo', 200.00, 0, 0.00, 200.00, 'titulo_sem_pagamento'),
    (3, true, 'ativo', 300.00, 1, 100.00, 200.00, 'pagamento_parcial'),
    (4, true, 'ativo', 150.00, 1, 200.00, -50.00, 'pagamento_a_maior'),
    (5, true, 'ativo', 100.00, 2, 100.00, 0.00, 'sem_divergencia'),
    (6, true, 'cancelado', 120.00, 1, 120.00, 0.00, 'titulo_cancelado_com_pagamento'),
    (7, true, 'ativo', 80.00, 0, 0.00, 80.00, 'titulo_sem_pagamento'),
    (8, true, 'ativo', 50.00, 0, 0.00, 50.00, 'titulo_sem_pagamento'),
    (9, true, 'ativo', 75.00, 1, 75.00, 0.00, 'sem_divergencia'),
    (10, true, 'cancelado', 120.00, 0, 0.00, 120.00, 'sem_divergencia'),
    (999, false, NULL, NULL, 1, 40.00, NULL, 'pagamento_sem_titulo')
) AS e(titulo_id, titulo_encontrado, situacao, valor_titulo,
       quantidade_pagamentos, total_pago, saldo, motivo);

SELECT pg_temp.ep23_conferir('onze referências e todos os indicadores', NOT EXISTS (
    (SELECT * FROM sql_semana_23.conciliacao EXCEPT ALL SELECT * FROM ep23_esperado)
    UNION ALL
    (SELECT * FROM ep23_esperado EXCEPT ALL SELECT * FROM sql_semana_23.conciliacao)
));

SELECT pg_temp.ep23_conferir('sete alertas', (SELECT array_agg(titulo_id ORDER BY titulo_id) FROM sql_semana_23.conciliacao WHERE motivo <> 'sem_divergencia') IS NOT DISTINCT FROM ARRAY[2,3,4,6,7,8,999]);

SELECT pg_temp.ep23_conferir('conservação dos oito pagamentos elegíveis e 735.00', (SELECT sum(quantidade_pagamentos) = 8 AND sum(total_pago) = 735.00 FROM sql_semana_23.conciliacao));

SELECT pg_temp.ep23_conferir('LEFT JOIN perde somente a referência sem título', NOT EXISTS (
    (SELECT * FROM ep23_left EXCEPT ALL SELECT * FROM ep23_esperado WHERE titulo_encontrado)
    UNION ALL
    (SELECT * FROM ep23_esperado WHERE titulo_encontrado EXCEPT ALL SELECT * FROM ep23_left)
));

WITH esperado AS (
    SELECT * FROM ep23_esperado WHERE titulo_id NOT IN (2, 8)
    UNION ALL
    SELECT * FROM (VALUES
        (2, true, 'ativo', 200.00, 1::bigint, 200.00, 0.00, 'sem_divergencia'),
        (8, true, 'ativo', 50.00, 1::bigint, 50.00, 0.00, 'sem_divergencia')
    ) AS alterados
)
SELECT pg_temp.ep23_conferir('corte inclusivo quita 2 e 8', NOT EXISTS (
    (SELECT * FROM ep23_limite_inclusivo EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM ep23_limite_inclusivo)
));

SAVEPOINT ep23_teste;
UPDATE sql_semana_23.pagamentos SET valor = 40.00 WHERE pagamento_id = 105;
WITH esperado AS (
    SELECT * FROM ep23_esperado WHERE titulo_id <> 5
    UNION ALL
    SELECT 5, true, 'ativo', 100.00, 2::bigint, 80.00, 20.00, 'pagamento_parcial'
)
SELECT pg_temp.ep23_conferir('pagamentos iguais são somados e geram oito alertas', NOT EXISTS (
    (SELECT * FROM sql_semana_23.conciliacao EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_23.conciliacao)
));

ROLLBACK TO SAVEPOINT ep23_teste;
DELETE FROM sql_semana_23.pagamentos;
WITH esperado AS (
    SELECT titulo_id, true AS titulo_encontrado, situacao, valor AS valor_titulo,
           0::bigint AS quantidade_pagamentos, 0.00 AS total_pago, valor AS saldo,
           CASE WHEN situacao = 'cancelado' THEN 'sem_divergencia'
                ELSE 'titulo_sem_pagamento' END AS motivo
    FROM sql_semana_23.titulos
)
SELECT pg_temp.ep23_conferir('ausência de pagamentos preserva os dez títulos', NOT EXISTS (
    (SELECT * FROM sql_semana_23.conciliacao EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_23.conciliacao)
));

DELETE FROM sql_semana_23.titulos;
SELECT pg_temp.ep23_conferir('ambas as tabelas vazias', NOT EXISTS (SELECT * FROM sql_semana_23.conciliacao));

ROLLBACK TO SAVEPOINT ep23_teste;
DELETE FROM sql_semana_23.titulos;
WITH esperado AS (
    SELECT titulo_id, false AS titulo_encontrado, NULL::text AS situacao,
           NULL::numeric AS valor_titulo, quantidade_pagamentos, total_pago,
           NULL::numeric AS saldo, 'pagamento_sem_titulo'::text AS motivo
    FROM ep23_esperado WHERE quantidade_pagamentos > 0
)
SELECT pg_temp.ep23_conferir('ausência de títulos preserva sete referências pagas', NOT EXISTS (
    (SELECT * FROM sql_semana_23.conciliacao EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_23.conciliacao)
));

ROLLBACK TO SAVEPOINT ep23_teste;
RELEASE SAVEPOINT ep23_teste;
ROLLBACK;
DO $validacao$
BEGIN
    IF to_regnamespace('sql_semana_23') IS NOT NULL
       OR to_regclass('pg_temp.ep23_left') IS NOT NULL
       OR to_regclass('pg_temp.ep23_limite_inclusivo') IS NOT NULL
       OR to_regclass('pg_temp.ep23_esperado') IS NOT NULL
       OR to_regprocedure('pg_temp.ep23_conferir(text,boolean)') IS NOT NULL THEN
        RAISE EXCEPTION 'Objetos permaneceram após ROLLBACK';
    END IF;
    RAISE NOTICE 'OK: ROLLBACK removeu os objetos do exercício';
    RAISE NOTICE 'Validação do episódio 23 concluída com sucesso (12 verificações).';
END
$validacao$;
