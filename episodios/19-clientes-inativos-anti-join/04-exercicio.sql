-- As views temporárias permitem conferir as mesmas consultas em 05.
-- Resolva cada variação separadamente antes de ler as soluções abaixo.
-- As consultas mantêm a massa original; nenhuma altera os dados.

-- Variação 1: inclua cadastros novos anteriores à referência.
-- Cadastros na referência ou posteriores ficam fora. Esperado: 1, 3, 4, 7, 9.
CREATE TEMP VIEW ep19_sem_corte_cadastro AS
SELECT c.cliente_id, c.nome
FROM sql_semana_19.clientes AS c
WHERE c.cadastrado_em < TIMESTAMP '2026-12-01 00:00:00'
  AND NOT EXISTS (
      SELECT 1
      FROM sql_semana_19.pedidos AS p
      WHERE p.cliente_id = c.cliente_id
        AND p.situacao = 'concluido'
        AND p.realizado_em >= TIMESTAMP '2026-09-01 00:00:00'
        AND p.realizado_em <  TIMESTAMP '2026-12-01 00:00:00'
  )
ORDER BY c.cliente_id;

SELECT cliente_id, nome FROM ep19_sem_corte_cadastro ORDER BY cliente_id;

-- Variação 2: qualquer situação conta como atividade. Esperado: 4, 7.
CREATE TEMP VIEW ep19_qualquer_situacao AS
SELECT c.cliente_id, c.nome
FROM sql_semana_19.clientes AS c
WHERE c.cadastrado_em < TIMESTAMP '2026-09-01 00:00:00'
  AND NOT EXISTS (
      SELECT 1
      FROM sql_semana_19.pedidos AS p
      WHERE p.cliente_id = c.cliente_id
        AND p.realizado_em >= TIMESTAMP '2026-09-01 00:00:00'
        AND p.realizado_em <  TIMESTAMP '2026-12-01 00:00:00'
  )
ORDER BY c.cliente_id;

SELECT cliente_id, nome FROM ep19_qualquer_situacao ORDER BY cliente_id;

-- Variação 3: inclua o limite superior. Esperado: 1, 3, 4.
CREATE TEMP VIEW ep19_limite_inclusivo AS
SELECT c.cliente_id, c.nome
FROM sql_semana_19.clientes AS c
WHERE c.cadastrado_em < TIMESTAMP '2026-09-01 00:00:00'
  AND NOT EXISTS (
      SELECT 1
      FROM sql_semana_19.pedidos AS p
      WHERE p.cliente_id = c.cliente_id
        AND p.situacao = 'concluido'
        AND p.realizado_em >= TIMESTAMP '2026-09-01 00:00:00'
        AND p.realizado_em <= TIMESTAMP '2026-12-01 00:00:00'
  )
ORDER BY c.cliente_id;

SELECT cliente_id, nome FROM ep19_limite_inclusivo ORDER BY cliente_id;

-- Variação 4: exija também compra concluída antiga. Esperado: 1.
CREATE TEMP VIEW ep19_com_compra_antiga AS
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
  AND EXISTS (
      SELECT 1
      FROM sql_semana_19.pedidos AS antigo
      WHERE antigo.cliente_id = c.cliente_id
        AND antigo.situacao = 'concluido'
        AND antigo.realizado_em < TIMESTAMP '2026-09-01 00:00:00'
  )
ORDER BY c.cliente_id;

SELECT cliente_id, nome FROM ep19_com_compra_antiga ORDER BY cliente_id;
