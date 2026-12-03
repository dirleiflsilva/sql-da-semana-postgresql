-- As views temporárias permitem conferir as mesmas consultas em 05.
-- Desafio: clientes cadastrados antes de 01/09 sem compras concluídas
-- em [01/09/2026 00:00, 01/12/2026 00:00). Tente antes do gabarito.

-- NOT EXISTS: esperado 1 Aurora, 3 Cedro, 4 Delta, 7 Girassol.
CREATE TEMP VIEW ep19_principal AS
SELECT c.cliente_id, c.nome
FROM sql_semana_19.clientes AS c
WHERE c.cadastrado_em < TIMESTAMP '2026-09-01 00:00:00'
  AND NOT EXISTS (
      SELECT 1
      FROM sql_semana_19.pedidos AS p
      WHERE p.cliente_id = c.cliente_id
        AND p.situacao = 'concluido'
        AND p.realizado_em >= TIMESTAMP '2026-09-01 00:00:00'
        AND p.realizado_em <  TIMESTAMP '2026-12-01 00:00:00'
  )
ORDER BY c.cliente_id;

SELECT cliente_id, nome FROM ep19_principal ORDER BY cliente_id;

-- LEFT JOIN: mesmos clientes. Os filtros dos pedidos pertencem ao ON.
-- pedido_id é obrigatório em pedidos; NULL no join marca ausência.
CREATE TEMP VIEW ep19_left_join AS
SELECT c.cliente_id, c.nome
FROM sql_semana_19.clientes AS c
LEFT JOIN sql_semana_19.pedidos AS p
  ON p.cliente_id = c.cliente_id
 AND p.situacao = 'concluido'
 AND p.realizado_em >= TIMESTAMP '2026-09-01 00:00:00'
 AND p.realizado_em <  TIMESTAMP '2026-12-01 00:00:00'
WHERE c.cadastrado_em < TIMESTAMP '2026-09-01 00:00:00'
  AND p.pedido_id IS NULL
ORDER BY c.cliente_id;

SELECT cliente_id, nome FROM ep19_left_join ORDER BY cliente_id;

-- Tentativa incorreta: retorna ZERO linhas devido ao pedido 110 sem cliente.
CREATE TEMP VIEW ep19_not_in_com_null AS
SELECT c.cliente_id, c.nome
FROM sql_semana_19.clientes AS c
WHERE c.cadastrado_em < TIMESTAMP '2026-09-01 00:00:00'
  AND c.cliente_id NOT IN (
      SELECT p.cliente_id
      FROM sql_semana_19.pedidos AS p
      WHERE p.situacao = 'concluido'
        AND p.realizado_em >= TIMESTAMP '2026-09-01 00:00:00'
        AND p.realizado_em <  TIMESTAMP '2026-12-01 00:00:00'
  )
ORDER BY c.cliente_id;

SELECT cliente_id, nome FROM ep19_not_in_com_null ORDER BY cliente_id;

-- NOT IN corrigido para esta chave externa obrigatória: exclui NULL na subconsulta.
CREATE TEMP VIEW ep19_not_in_sem_null AS
SELECT c.cliente_id, c.nome
FROM sql_semana_19.clientes AS c
WHERE c.cadastrado_em < TIMESTAMP '2026-09-01 00:00:00'
  AND c.cliente_id NOT IN (
      SELECT p.cliente_id
      FROM sql_semana_19.pedidos AS p
      WHERE p.cliente_id IS NOT NULL
        AND p.situacao = 'concluido'
        AND p.realizado_em >= TIMESTAMP '2026-09-01 00:00:00'
        AND p.realizado_em <  TIMESTAMP '2026-12-01 00:00:00'
  )
ORDER BY c.cliente_id;

SELECT cliente_id, nome FROM ep19_not_in_sem_null ORDER BY cliente_id;

-- Índice candidato: não há garantia de uso ou vantagem nesta massa pequena.
CREATE INDEX pedidos_cliente_situacao_data_idx
    ON sql_semana_19.pedidos (cliente_id, situacao, realizado_em);

ANALYZE sql_semana_19.clientes;
ANALYZE sql_semana_19.pedidos;

-- Compare os planos, sem forçar métodos de acesso ou presumir benchmark.
EXPLAIN (ANALYZE, BUFFERS)
SELECT cliente_id, nome FROM ep19_principal ORDER BY cliente_id;

EXPLAIN (ANALYZE, BUFFERS)
SELECT cliente_id, nome FROM ep19_left_join ORDER BY cliente_id;

