-- Execute após 01 a 04, na mesma conexão. EXCEPT ALL preserva multiplicidade.
CREATE FUNCTION pg_temp.ep22_conferir(nome text, correto boolean)
RETURNS void LANGUAGE plpgsql AS $funcao$
BEGIN
    IF correto IS DISTINCT FROM true THEN
        RAISE EXCEPTION 'Validação divergente: %', nome;
    END IF;
    RAISE NOTICE 'OK: %', nome;
END
$funcao$;

WITH esperado (venda_id, emitida_em, filial, canal, valor, situacao) AS (
VALUES
    (1, DATE '2026-12-01', '01', 'loja',   100.00, 'faturada'),
    (2, DATE '2026-12-05', '01', 'loja',   150.00, 'faturada'),
    (3, DATE '2026-12-10', '01', 'online', 200.00, 'faturada'),
    (4, DATE '2026-12-12', '01', NULL,      50.00, 'faturada'),
    (5, DATE '2026-12-15', '02', 'loja',   300.00, 'faturada'),
    (6, DATE '2026-12-20', '02', 'online', 400.00, 'faturada'),
    (7, DATE '2026-12-24', '02', 'online', 100.00, 'cancelada'),
    (8, DATE '2026-11-30', '01', 'loja',   900.00, 'faturada'),
    (9, DATE '2027-01-01', '02', 'loja',   800.00, 'faturada')
)
SELECT pg_temp.ep22_conferir('massa completa de vendas', NOT EXISTS (
    (SELECT * FROM sql_semana_22.vendas EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_22.vendas)
));

SELECT pg_temp.ep22_conferir('cancelamento e limites do período',
    (SELECT array_agg(venda_id ORDER BY venda_id) FROM sql_semana_22.base)
    IS NOT DISTINCT FROM ARRAY[1,2,3,4,5,6]);

WITH esperado (filial, canal, nivel, quantidade, faturamento) AS (
VALUES
    ('01'::text, 'loja'::text, 0, 2::bigint, 250.00),
    ('01', 'online', 0, 1, 200.00),
    ('01', NULL,     0, 1,  50.00),
    ('01', NULL,     1, 4, 500.00),
    ('02', 'loja',   0, 1, 300.00),
    ('02', 'online', 0, 1, 400.00),
    ('02', NULL,     1, 2, 700.00),
    (NULL, NULL,     3, 6,1200.00)
)
SELECT pg_temp.ep22_conferir('oito linhas completas e NULL do dado', NOT EXISTS (
    (SELECT * FROM sql_semana_22.resumo EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_22.resumo)
));

WITH esperado (filial, canal, tipo, quantidade, faturamento) AS (
VALUES
    ('01', 'loja', 'Detalhe', 2::bigint, 250.00),
    ('01', 'online', 'Detalhe', 1, 200.00),
    ('01', 'Canal não informado', 'Detalhe', 1, 50.00),
    ('01', 'Todos os canais', 'Subtotal da filial', 4, 500.00),
    ('02', 'loja', 'Detalhe', 1, 300.00),
    ('02', 'online', 'Detalhe', 1, 400.00),
    ('02', 'Todos os canais', 'Subtotal da filial', 2, 700.00),
    ('Todas as filiais', 'Todos os canais', 'Total geral', 6, 1200.00)
)
SELECT pg_temp.ep22_conferir('rótulos distinguem canal desconhecido de subtotal', NOT EXISTS (
    (SELECT filial, canal, tipo, quantidade, faturamento FROM ep22_rotulos EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT filial, canal, tipo, quantidade, faturamento FROM ep22_rotulos)
));

WITH esperado AS (
SELECT * FROM sql_semana_22.resumo
)
SELECT pg_temp.ep22_conferir('equivalência com UNION ALL', NOT EXISTS (
    (SELECT * FROM ep22_union_all EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM ep22_union_all)
));

WITH esperado AS (
SELECT * FROM sql_semana_22.resumo
)
SELECT pg_temp.ep22_conferir('equivalência com ROLLUP', NOT EXISTS (
    (SELECT * FROM ep22_rollup EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM ep22_rollup)
));

SELECT pg_temp.ep22_conferir('soma indevida entre níveis e total correto',
    (SELECT sum(faturamento) = 3600.00 FROM sql_semana_22.resumo)
    AND (SELECT quantidade = 6 AND faturamento = 1200.00
         FROM sql_semana_22.resumo WHERE nivel = 3));

WITH esperado AS (
SELECT * FROM sql_semana_22.resumo
UNION ALL
SELECT * FROM (VALUES
    (NULL::text, 'loja'::text, 2, 3::bigint, 550.00),
    (NULL, 'online', 2, 2, 600.00),
    (NULL, NULL, 2, 1, 50.00)
) AS canais
)
SELECT pg_temp.ep22_conferir('exercício por canal: onze linhas completas', NOT EXISTS (
    (SELECT * FROM ep22_por_canal EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM ep22_por_canal)
));

WITH esperado AS (
SELECT * FROM ep22_por_canal
)
SELECT pg_temp.ep22_conferir('equivalência com CUBE', NOT EXISTS (
    (SELECT * FROM ep22_cube EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM ep22_cube)
));

WITH esperado (filial, canal, nivel, quantidade, faturamento) AS (
VALUES
    ('01'::text, 'loja'::text, 0, 2::bigint, 250.00),
    ('01', 'online', 0, 1, 200.00),
    ('01', NULL, 0, 1, 50.00),
    ('01', NULL, 1, 4, 500.00),
    (NULL, NULL, 3, 4, 500.00)
)
SELECT pg_temp.ep22_conferir('filtro por filial antes de agregar', NOT EXISTS (
    (SELECT * FROM ep22_filial_01 EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM ep22_filial_01)
));

WITH esperado (filial, canal, nivel, quantidade, faturamento) AS (
VALUES (NULL::text, NULL::text, 3, 0::bigint, NULL::numeric)
)
SELECT pg_temp.ep22_conferir('entrada vazia: total único com count zero e sum NULL', NOT EXISTS (
    (SELECT * FROM ep22_sem_vendas EXCEPT ALL SELECT * FROM esperado)
    UNION ALL
    (SELECT * FROM esperado EXCEPT ALL SELECT * FROM ep22_sem_vendas)
));

ROLLBACK;
DO $validacao$
BEGIN
    IF to_regnamespace('sql_semana_22') IS NOT NULL
       OR to_regclass('pg_temp.ep22_rotulos') IS NOT NULL
       OR to_regclass('pg_temp.ep22_union_all') IS NOT NULL
       OR to_regclass('pg_temp.ep22_rollup') IS NOT NULL
       OR to_regclass('pg_temp.ep22_por_canal') IS NOT NULL
       OR to_regclass('pg_temp.ep22_cube') IS NOT NULL
       OR to_regclass('pg_temp.ep22_filial_01') IS NOT NULL
       OR to_regclass('pg_temp.ep22_sem_vendas') IS NOT NULL
       OR to_regprocedure('pg_temp.ep22_conferir(text,boolean)') IS NOT NULL THEN
        RAISE EXCEPTION 'Objetos permaneceram após ROLLBACK';
    END IF;
    RAISE NOTICE 'OK: ROLLBACK removeu os objetos do exercício';
    RAISE NOTICE 'Validação do episódio 22 concluída com sucesso (12 verificações).';
END
$validacao$;
