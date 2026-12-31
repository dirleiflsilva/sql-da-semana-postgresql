-- Gabaritos das três variações. Cada uma parte dos dados originais.
-- 1. LEFT JOIN a partir dos títulos: perde a referência 999; seis alertas.
CREATE TEMP VIEW ep23_left AS
WITH pagos AS (
    SELECT
        titulo_id,
        count(*) AS quantidade_pagamentos,
        sum(valor) AS total_pago
    FROM sql_semana_23.pagamentos
    WHERE situacao = 'confirmado'
      AND ocorrido_em < TIMESTAMPTZ '2027-01-01 00:00:00-03'
    GROUP BY titulo_id
), base AS (
    SELECT
        coalesce(t.titulo_id, p.titulo_id) AS titulo_id,
        t.titulo_id IS NOT NULL AS titulo_encontrado,
        t.situacao,
        t.valor AS valor_titulo,
        coalesce(p.quantidade_pagamentos, 0) AS quantidade_pagamentos,
        coalesce(p.total_pago, 0.00) AS total_pago
    FROM sql_semana_23.titulos AS t
    LEFT JOIN pagos AS p ON p.titulo_id = t.titulo_id
)
SELECT *,
    valor_titulo - total_pago AS saldo,
    CASE
        WHEN NOT titulo_encontrado
            THEN 'pagamento_sem_titulo'
        WHEN situacao = 'cancelado' AND quantidade_pagamentos > 0
            THEN 'titulo_cancelado_com_pagamento'
        WHEN situacao = 'cancelado'
            THEN 'sem_divergencia'
        WHEN quantidade_pagamentos = 0
            THEN 'titulo_sem_pagamento'
        WHEN total_pago < valor_titulo
            THEN 'pagamento_parcial'
        WHEN total_pago > valor_titulo
            THEN 'pagamento_a_maior'
        ELSE 'sem_divergencia'
    END AS motivo
FROM base;

SELECT * FROM ep23_left WHERE motivo <> 'sem_divergencia' ORDER BY titulo_id;

-- 2. Corte inclusivo: 2 e 8 passam a quitados; cinco alertas.
CREATE TEMP VIEW ep23_limite_inclusivo AS
WITH pagos AS (
    SELECT
        titulo_id,
        count(*) AS quantidade_pagamentos,
        sum(valor) AS total_pago
    FROM sql_semana_23.pagamentos
    WHERE situacao = 'confirmado'
      AND ocorrido_em <= TIMESTAMPTZ '2027-01-01 00:00:00-03'
    GROUP BY titulo_id
), base AS (
    SELECT
        coalesce(t.titulo_id, p.titulo_id) AS titulo_id,
        t.titulo_id IS NOT NULL AS titulo_encontrado,
        t.situacao,
        t.valor AS valor_titulo,
        coalesce(p.quantidade_pagamentos, 0) AS quantidade_pagamentos,
        coalesce(p.total_pago, 0.00) AS total_pago
    FROM sql_semana_23.titulos AS t
    FULL JOIN pagos AS p ON p.titulo_id = t.titulo_id
)
SELECT *,
    valor_titulo - total_pago AS saldo,
    CASE
        WHEN NOT titulo_encontrado
            THEN 'pagamento_sem_titulo'
        WHEN situacao = 'cancelado' AND quantidade_pagamentos > 0
            THEN 'titulo_cancelado_com_pagamento'
        WHEN situacao = 'cancelado'
            THEN 'sem_divergencia'
        WHEN quantidade_pagamentos = 0
            THEN 'titulo_sem_pagamento'
        WHEN total_pago < valor_titulo
            THEN 'pagamento_parcial'
        WHEN total_pago > valor_titulo
            THEN 'pagamento_a_maior'
        ELSE 'sem_divergencia'
    END AS motivo
FROM base;

SELECT * FROM ep23_limite_inclusivo WHERE motivo <> 'sem_divergencia' ORDER BY titulo_id;

-- 3. Dois pagamentos legítimos de 40.00: total 80.00, saldo 20.00; oito alertas.
SAVEPOINT ep23_variacao;
UPDATE sql_semana_23.pagamentos SET valor = 40.00 WHERE pagamento_id = 105;
SELECT * FROM sql_semana_23.conciliacao
WHERE motivo <> 'sem_divergencia' ORDER BY titulo_id;
SELECT titulo_id, sum(valor) AS total_correto, sum(DISTINCT valor) AS total_incorreto
FROM sql_semana_23.pagamentos
WHERE titulo_id = 5 AND situacao = 'confirmado'
  AND ocorrido_em < TIMESTAMPTZ '2027-01-01 00:00:00-03'
GROUP BY titulo_id;
ROLLBACK TO SAVEPOINT ep23_variacao;
RELEASE SAVEPOINT ep23_variacao;
-- Os dados originais foram restaurados antes da validação.
