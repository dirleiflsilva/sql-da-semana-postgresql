-- Execute depois de 01 a 04 na mesma conexão.
DO $validacao$
BEGIN
    IF EXISTS (
        WITH esperado (cliente_id, nome, cadastrado_em) AS (VALUES
    (1, 'Aurora',    TIMESTAMP '2026-02-10 09:00:00'),
    (2, 'Brisa',     TIMESTAMP '2026-01-15 10:00:00'),
    (3, 'Cedro',     TIMESTAMP '2026-07-20 08:00:00'),
    (4, 'Delta',     TIMESTAMP '2026-02-01 11:00:00'),
    (5, 'Estrela',   TIMESTAMP '2026-11-15 12:00:00'),
    (6, 'Farol',     TIMESTAMP '2026-05-05 09:00:00'),
    (7, 'Girassol',  TIMESTAMP '2026-03-03 14:00:00'),
    (8, 'Horizonte', TIMESTAMP '2026-04-10 15:00:00'),
    (9, 'Ipê',       TIMESTAMP '2026-11-01 10:00:00')
        )
        (SELECT * FROM sql_semana_19.clientes EXCEPT ALL SELECT * FROM esperado)
        UNION ALL
        (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_19.clientes)
    ) THEN
        RAISE EXCEPTION 'Massa divergente: clientes';
    END IF;
    RAISE NOTICE 'OK: massa completa de clientes';
END
$validacao$;

DO $validacao$
BEGIN
    IF EXISTS (
        WITH esperado (pedido_id, cliente_id, realizado_em, situacao) AS (VALUES
    (101, 1,    TIMESTAMP '2026-08-31 23:59:59',        'concluido'),
    (102, 2,    TIMESTAMP '2026-09-01 00:00:00',        'concluido'),
    (103, 3,    TIMESTAMP '2026-10-10 10:00:00',        'cancelado'),
    (104, 5,    TIMESTAMP '2026-11-20 14:00:00',        'concluido'),
    (105, 6,    TIMESTAMP '2026-11-30 23:59:59.999999', 'concluido'),
    (106, 7,    TIMESTAMP '2026-12-01 00:00:00',        'concluido'),
    (107, 8,    TIMESTAMP '2026-07-01 10:00:00',        'concluido'),
    (108, 8,    TIMESTAMP '2026-10-20 11:00:00',        'concluido'),
    (109, 8,    TIMESTAMP '2026-11-10 16:00:00',        'concluido'),
    (110, NULL, TIMESTAMP '2026-10-15 12:00:00',        'concluido'),
    (111, 1,    TIMESTAMP '2026-10-17 09:00:00',        'pendente')
        )
        (SELECT * FROM sql_semana_19.pedidos EXCEPT ALL SELECT * FROM esperado)
        UNION ALL
        (SELECT * FROM esperado EXCEPT ALL SELECT * FROM sql_semana_19.pedidos)
    ) THEN
        RAISE EXCEPTION 'Massa divergente: pedidos';
    END IF;
    RAISE NOTICE 'OK: massa completa de pedidos';
END
$validacao$;

-- Compara identificador, nome e multiplicidade, sem fixar o plano físico.
CREATE FUNCTION pg_temp.ep19_conferir(resultado regclass, ids integer[])
RETURNS void LANGUAGE plpgsql AS $funcao$
DECLARE
    divergente boolean;
BEGIN
    EXECUTE format(
        'WITH esperado AS (
            SELECT c.cliente_id, c.nome
            FROM unnest($1) AS e(cliente_id)
            JOIN sql_semana_19.clientes AS c USING (cliente_id)
        )
        SELECT EXISTS (
            (SELECT * FROM %s EXCEPT ALL SELECT * FROM esperado)
            UNION ALL
            (SELECT * FROM esperado EXCEPT ALL SELECT * FROM %s)
        )', resultado, resultado)
    INTO divergente USING ids;
    IF divergente THEN
        RAISE EXCEPTION 'Resultado divergente: %', resultado;
    END IF;
    RAISE NOTICE 'OK: %', resultado;
END
$funcao$;

SELECT pg_temp.ep19_conferir('ep19_principal', ARRAY[1, 3, 4, 7]::integer[]);
SELECT pg_temp.ep19_conferir('ep19_left_join', ARRAY[1, 3, 4, 7]::integer[]);
SELECT pg_temp.ep19_conferir('ep19_not_in_com_null', ARRAY[]::integer[]);
SELECT pg_temp.ep19_conferir('ep19_not_in_sem_null', ARRAY[1, 3, 4, 7]::integer[]);
SELECT pg_temp.ep19_conferir('ep19_sem_corte_cadastro', ARRAY[1, 3, 4, 7, 9]::integer[]);
SELECT pg_temp.ep19_conferir('ep19_qualquer_situacao', ARRAY[4, 7]::integer[]);
SELECT pg_temp.ep19_conferir('ep19_limite_inclusivo', ARRAY[1, 3, 4]::integer[]);
SELECT pg_temp.ep19_conferir('ep19_com_compra_antiga', ARRAY[1]::integer[]);

DO $validacao$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_index
        WHERE indexrelid = 'sql_semana_19.pedidos_cliente_situacao_data_idx'::regclass
          AND indrelid = 'sql_semana_19.pedidos'::regclass
          AND indisvalid
          AND pg_get_indexdef(indexrelid, 1, true) = 'cliente_id'
          AND pg_get_indexdef(indexrelid, 2, true) = 'situacao'
          AND pg_get_indexdef(indexrelid, 3, true) = 'realizado_em'
          AND indnkeyatts = 3
    ) THEN
        RAISE EXCEPTION 'Índice candidato ausente ou divergente';
    END IF;
    RAISE NOTICE 'OK: índice candidato válido nas três colunas';
END
$validacao$;

-- Demonstra causalmente a armadilha de NULL, sem alterar a massa original.
SAVEPOINT sem_pedido_nulo;
DELETE FROM sql_semana_19.pedidos WHERE cliente_id IS NULL;
DO $validacao$
BEGIN
    IF (SELECT array_agg(cliente_id ORDER BY cliente_id) FROM ep19_not_in_com_null)
           IS DISTINCT FROM ARRAY[1,3,4,7]
       OR (SELECT array_agg(cliente_id ORDER BY cliente_id) FROM ep19_principal)
           IS DISTINCT FROM ARRAY[1,3,4,7] THEN
        RAISE EXCEPTION 'Retirada do pedido sem cliente produziu resultado divergente';
    END IF;
    RAISE NOTICE 'OK: retirar NULL restaura NOT IN e preserva NOT EXISTS';
END
$validacao$;
ROLLBACK TO SAVEPOINT sem_pedido_nulo;
RELEASE SAVEPOINT sem_pedido_nulo;

-- Confere os limites do cadastro sem modificar a massa original.
SAVEPOINT limites_cadastro;
INSERT INTO sql_semana_19.clientes VALUES
    (10, 'Cadastro no início', TIMESTAMP '2026-09-01 00:00:00'),
    (11, 'Cadastro na referência', TIMESTAMP '2026-12-01 00:00:00'),
    (12, 'Cadastro futuro', TIMESTAMP '2026-12-02 00:00:00');
DO $validacao$
BEGIN
    IF (SELECT array_agg(cliente_id ORDER BY cliente_id) FROM ep19_principal)
           IS DISTINCT FROM ARRAY[1,3,4,7]
       OR (SELECT array_agg(cliente_id ORDER BY cliente_id) FROM ep19_sem_corte_cadastro)
           IS DISTINCT FROM ARRAY[1,3,4,7,9,10] THEN
        RAISE EXCEPTION 'Limites de cadastro produziram resultado divergente';
    END IF;
    RAISE NOTICE 'OK: limites de cadastro no início, na referência e no futuro';
END
$validacao$;
ROLLBACK TO SAVEPOINT limites_cadastro;
RELEASE SAVEPOINT limites_cadastro;

-- Desfaz schema, massa, índice, views e função temporária.
ROLLBACK;
DO $validacao$
BEGIN
    IF to_regnamespace('sql_semana_19') IS NOT NULL
       OR to_regclass('pg_temp.ep19_principal') IS NOT NULL
       OR to_regclass('pg_temp.ep19_left_join') IS NOT NULL
       OR to_regclass('pg_temp.ep19_not_in_com_null') IS NOT NULL
       OR to_regclass('pg_temp.ep19_not_in_sem_null') IS NOT NULL
       OR to_regclass('pg_temp.ep19_sem_corte_cadastro') IS NOT NULL
       OR to_regclass('pg_temp.ep19_qualquer_situacao') IS NOT NULL
       OR to_regclass('pg_temp.ep19_limite_inclusivo') IS NOT NULL
       OR to_regclass('pg_temp.ep19_com_compra_antiga') IS NOT NULL
       OR to_regprocedure('pg_temp.ep19_conferir(regclass,integer[])') IS NOT NULL THEN
        RAISE EXCEPTION 'Objetos permaneceram após ROLLBACK';
    END IF;
    RAISE NOTICE 'OK: ROLLBACK removeu os objetos do exercício';
    RAISE NOTICE 'Validação do episódio 19 concluída com sucesso (14 verificações).';
END
$validacao$;
