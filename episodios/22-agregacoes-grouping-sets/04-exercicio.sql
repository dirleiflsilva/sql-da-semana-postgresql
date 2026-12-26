-- Tente resolver as três variações do post antes de executar o gabarito.
-- Cada variação é independente e preserva a massa original.

-- 1. Acrescente (canal): onze linhas, incluindo três de nível 2.
CREATE TEMP VIEW ep22_por_canal AS
SELECT filial, canal, GROUPING(filial, canal) AS nivel,
       count(*) AS quantidade, sum(valor) AS faturamento
FROM sql_semana_22.base
GROUP BY GROUPING SETS ((filial, canal), (filial), (canal), ());

SELECT * FROM ep22_por_canal
ORDER BY nivel, filial NULLS LAST, canal NULLS LAST;
-- Nível 2: loja = 550.00 (3), online = 600.00 (2), NULL = 50.00 (1).
-- CUBE(filial, canal) gera estes mesmos quatro agrupamentos.
CREATE TEMP VIEW ep22_cube AS
SELECT filial, canal, GROUPING(filial, canal) AS nivel,
       count(*) AS quantidade, sum(valor) AS faturamento
FROM sql_semana_22.base
GROUP BY CUBE (filial, canal);

-- 2. Filtre ANTES de agregar: o total geral do recorte será 500.00 (4).
CREATE TEMP VIEW ep22_filial_01 AS
SELECT filial, canal, GROUPING(filial, canal) AS nivel,
       count(*) AS quantidade, sum(valor) AS faturamento
FROM sql_semana_22.base
WHERE filial = '01'
GROUP BY GROUPING SETS ((filial, canal), (filial), ());

SELECT * FROM ep22_filial_01
ORDER BY filial NULLS LAST, nivel, canal NULLS LAST;

-- 3. Período sem vendas: () ainda produz uma linha, count = 0 e sum = NULL.
CREATE TEMP VIEW ep22_sem_vendas AS
SELECT filial, canal, GROUPING(filial, canal) AS nivel,
       count(*) AS quantidade, sum(valor) AS faturamento
FROM sql_semana_22.vendas
WHERE situacao = 'faturada'
  AND emitida_em >= DATE '2027-02-01'
  AND emitida_em <  DATE '2027-03-01'
GROUP BY GROUPING SETS ((filial, canal), (filial), ());

SELECT * FROM ep22_sem_vendas;

-- Contrato alternativo de apresentação: representar ausência por zero.
SELECT quantidade, coalesce(faturamento, 0) AS faturamento
FROM ep22_sem_vendas WHERE nivel = 3;
