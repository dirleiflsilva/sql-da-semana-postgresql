-- Resolva cada variação separadamente. Nenhuma altera a massa original.

-- Ambas as regras: somente 303.
CREATE TEMP VIEW ep21_ambas AS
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
  AND (repeticao_rapida AND concentracao_5min)
ORDER BY conta_id, ocorrida_em, transacao_id;

SELECT * FROM ep21_ambas ORDER BY conta_id, ocorrida_em, transacao_id;

-- Menos de 60 segundos: 102, 203, 302 e 303.
CREATE TEMP VIEW ep21_menos_60 AS
SELECT
    transacao_id,
    conta_id,
    ocorrida_em,
    valor,
    quantidade_5min,
    total_5min,
    (valor = valor_anterior AND ocorrida_em - instante_anterior < INTERVAL '60 seconds') IS TRUE AS repeticao_rapida,
    concentracao_5min
FROM sql_semana_21.indicadores
WHERE ocorrida_em >= TIMESTAMPTZ '2026-12-17 00:00:00-03'
  AND ocorrida_em <  TIMESTAMPTZ '2026-12-18 00:00:00-03'
  AND ((valor = valor_anterior AND ocorrida_em - instante_anterior < INTERVAL '60 seconds') IS TRUE OR concentracao_5min)
ORDER BY conta_id, ocorrida_em, transacao_id;

SELECT * FROM ep21_menos_60 ORDER BY conta_id, ocorrida_em, transacao_id;

-- Concentração a partir de R$ 3.000,01: 102, 303 e 403.
CREATE TEMP VIEW ep21_limite_maior AS
SELECT
    transacao_id,
    conta_id,
    ocorrida_em,
    valor,
    quantidade_5min,
    total_5min,
    repeticao_rapida,
    (quantidade_5min >= 3 AND total_5min >= 3000.01) AS concentracao_5min
FROM sql_semana_21.indicadores
WHERE ocorrida_em >= TIMESTAMPTZ '2026-12-17 00:00:00-03'
  AND ocorrida_em <  TIMESTAMPTZ '2026-12-18 00:00:00-03'
  AND (repeticao_rapida OR (quantidade_5min >= 3 AND total_5min >= 3000.01))
ORDER BY conta_id, ocorrida_em, transacao_id;

SELECT * FROM ep21_limite_maior ORDER BY conta_id, ocorrida_em, transacao_id;

-- ERRO proposital: retirar 16/12 antes das janelas perde o alerta 102.
CREATE TEMP VIEW ep21_indicadores_sem_contexto AS
WITH contexto AS (
    SELECT transacao_id, conta_id, ocorrida_em, valor
    FROM sql_semana_21.transacoes
    WHERE situacao = 'aprovada'
      AND ocorrida_em >= TIMESTAMPTZ '2026-12-17 00:00:00-03'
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

CREATE TEMP VIEW ep21_sem_contexto AS
SELECT
    transacao_id,
    conta_id,
    ocorrida_em,
    valor,
    quantidade_5min,
    total_5min,
    repeticao_rapida,
    concentracao_5min
FROM ep21_indicadores_sem_contexto
WHERE ocorrida_em >= TIMESTAMPTZ '2026-12-17 00:00:00-03'
  AND ocorrida_em <  TIMESTAMPTZ '2026-12-18 00:00:00-03'
  AND (repeticao_rapida OR concentracao_5min)
ORDER BY conta_id, ocorrida_em, transacao_id;

SELECT * FROM ep21_sem_contexto ORDER BY conta_id, ocorrida_em, transacao_id;
