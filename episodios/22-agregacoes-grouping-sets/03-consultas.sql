-- A view comum nomeia o recorte; ela não armazena o resultado.
CREATE VIEW sql_semana_22.base AS
SELECT venda_id, filial, canal, valor
FROM sql_semana_22.vendas
WHERE situacao = 'faturada'
  AND emitida_em >= DATE '2026-12-01'
  AND emitida_em <  DATE '2027-01-01';

CREATE VIEW sql_semana_22.resumo AS
SELECT
    filial,
    canal,
    GROUPING(filial, canal) AS nivel,
    count(*) AS quantidade,
    sum(valor) AS faturamento
FROM sql_semana_22.base
GROUP BY GROUPING SETS ((filial, canal), (filial), ());

-- Oito linhas: cinco detalhes, dois subtotais e um total geral.
SELECT filial, canal, nivel, quantidade, faturamento
FROM sql_semana_22.resumo
ORDER BY filial NULLS LAST, nivel, canal NULLS LAST;

-- O bit da direita corresponde ao canal: 0 = detalhe, 1 = subtotal,
-- 3 = total geral. NULL armazenado não muda o nível do detalhe.
CREATE TEMP VIEW ep22_rotulos AS
SELECT
    CASE WHEN nivel = 3 THEN 'Todas as filiais'
         ELSE filial END AS filial,
    CASE WHEN nivel IN (1, 3) THEN 'Todos os canais'
         ELSE coalesce(canal, 'Canal não informado') END AS canal,
    CASE nivel
        WHEN 0 THEN 'Detalhe'
        WHEN 1 THEN 'Subtotal da filial'
        WHEN 3 THEN 'Total geral'
    END AS tipo,
    quantidade,
    faturamento,
    resumo.filial AS filial_original,
    resumo.canal AS canal_original,
    nivel
FROM sql_semana_22.resumo;

-- A ordenação usa as chaves originais, antes dos rótulos.
SELECT filial, canal, tipo, quantidade, faturamento
FROM ep22_rotulos
ORDER BY filial_original NULLS LAST, nivel, canal_original NULLS LAST;

-- ERRO proposital: cada venda participa de três níveis; soma = 3600.00.
SELECT sum(faturamento) AS soma_indevida_entre_niveis
FROM sql_semana_22.resumo;

-- Total correto: seis vendas e 1200.00.
SELECT quantidade, faturamento
FROM sql_semana_22.resumo
WHERE nivel = 3;

-- Alternativa com UNION ALL: as colunas omitidas recebem NULL explícito.
CREATE TEMP VIEW ep22_union_all AS
SELECT filial, canal, 0 AS nivel, count(*) AS quantidade, sum(valor) AS faturamento
FROM sql_semana_22.base GROUP BY filial, canal
UNION ALL
SELECT filial, NULL::text, 1, count(*), sum(valor)
FROM sql_semana_22.base GROUP BY filial
UNION ALL
SELECT NULL::text, NULL::text, 3, count(*), sum(valor)
FROM sql_semana_22.base;

-- ROLLUP gera os mesmos três agrupamentos para estas duas dimensões.
CREATE TEMP VIEW ep22_rollup AS
SELECT filial, canal, GROUPING(filial, canal) AS nivel,
       count(*) AS quantidade, sum(valor) AS faturamento
FROM sql_semana_22.base
GROUP BY ROLLUP (filial, canal);

-- Massa pequena: o plano serve à leitura, não estabelece ganho universal
-- sobre UNION ALL. Compare cargas representativas antes de concluir.
EXPLAIN (ANALYZE, BUFFERS)
SELECT * FROM sql_semana_22.resumo
ORDER BY filial NULLS LAST, nivel, canal NULLS LAST;
