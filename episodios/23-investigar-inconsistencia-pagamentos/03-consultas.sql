-- Tente resolver o desafio antes de executar esta solução.
-- Agregue os pagamentos elegíveis antes do FULL JOIN: uma linha por referência.
-- Não há limite inferior; o instante de corte tem offset explícito.
CREATE VIEW sql_semana_23.conciliacao AS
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


-- Sete alertas. Valor e saldo da referência 999 permanecem NULL.
SELECT
    titulo_id,
    valor_titulo,
    quantidade_pagamentos,
    total_pago,
    saldo,
    motivo
FROM sql_semana_23.conciliacao
WHERE motivo <> 'sem_divergencia'
ORDER BY titulo_id;

-- Onze referências conciliadas, incluindo os casos sem divergência.
SELECT * FROM sql_semana_23.conciliacao ORDER BY titulo_id;
-- O título 5 reúne dois pagamentos; SUM(DISTINCT valor) não é uma correção de join.
-- A prioridade do CASE mantém o título 6 como cancelado com pagamento, com saldo zero.
