-- Desafio: tente resolver antes de executar este gabarito.
-- Relatório de 17/12/2026 em UTC-03:00; somente aprovações.
-- Repetição: mesmo valor do predecessor em até 60 segundos (inclusive).
-- Concentração: pelo menos 3 aprovações e R$ 3.000 em 5 minutos fechados.
-- A sequência desempata pelo ID; RANGE inclui todos os pares do instante.

CREATE VIEW sql_semana_21.indicadores AS
WITH contexto AS (
    SELECT transacao_id, conta_id, ocorrida_em, valor
    FROM sql_semana_21.transacoes
    WHERE situacao = 'aprovada'
      AND ocorrida_em >= TIMESTAMPTZ '2026-12-16 23:55:00-03'
      AND ocorrida_em <  TIMESTAMPTZ '2026-12-18 00:00:00-03'
), janelas AS (
    SELECT *,
        lag(ocorrida_em) OVER sequencia AS instante_anterior,
        lag(valor) OVER sequencia AS valor_anterior,
        count(*) OVER ultimos_cinco_minutos AS quantidade_5min,
        sum(valor) OVER ultimos_cinco_minutos AS total_5min
    FROM contexto
    WINDOW
        sequencia AS (
            PARTITION BY conta_id
            ORDER BY ocorrida_em, transacao_id
        ),
        ultimos_cinco_minutos AS (
            PARTITION BY conta_id
            ORDER BY ocorrida_em
            RANGE BETWEEN INTERVAL '5 minutes' PRECEDING AND CURRENT ROW
        )
)
SELECT *,
    coalesce(
        valor = valor_anterior
        AND ocorrida_em - instante_anterior <= INTERVAL '60 seconds',
        false
    ) AS repeticao_rapida,
    quantidade_5min >= 3 AND total_5min >= 3000.00 AS concentracao_5min
FROM janelas;

-- Guardamos a consulta para validar a mesma definição em 05.
CREATE TEMP VIEW ep21_alertas AS
SELECT
    transacao_id,
    conta_id,
    ocorrida_em,
    valor,
    quantidade_5min,
    total_5min,
    repeticao_rapida,
    concentracao_5min
FROM sql_semana_21.indicadores
WHERE ocorrida_em >= TIMESTAMPTZ '2026-12-17 00:00:00-03'
  AND ocorrida_em <  TIMESTAMPTZ '2026-12-18 00:00:00-03'
  AND (repeticao_rapida OR concentracao_5min)
ORDER BY conta_id, ocorrida_em, transacao_id;

SELECT * FROM ep21_alertas ORDER BY conta_id, ocorrida_em, transacao_id;

-- Inspecione também eventos que não geram alerta e seus predecessores.
SELECT * FROM sql_semana_21.indicadores
ORDER BY conta_id, ocorrida_em, transacao_id;

-- Massa didática: este plano não é um benchmark nem define índices.
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM ep21_alertas ORDER BY conta_id, ocorrida_em, transacao_id;
