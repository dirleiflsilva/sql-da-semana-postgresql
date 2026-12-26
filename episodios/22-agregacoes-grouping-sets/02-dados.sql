-- Nove vendas sintéticas do artigo; cada linha representa uma venda.
INSERT INTO sql_semana_22.vendas VALUES
    (1, '2026-12-01', '01', 'loja',   100.00, 'faturada'),
    (2, '2026-12-05', '01', 'loja',   150.00, 'faturada'),
    (3, '2026-12-10', '01', 'online', 200.00, 'faturada'),
    (4, '2026-12-12', '01', NULL,      50.00, 'faturada'),
    (5, '2026-12-15', '02', 'loja',   300.00, 'faturada'),
    (6, '2026-12-20', '02', 'online', 400.00, 'faturada'),
    (7, '2026-12-24', '02', 'online', 100.00, 'cancelada'),
    (8, '2026-11-30', '01', 'loja',   900.00, 'faturada'),
    (9, '2027-01-01', '02', 'loja',   800.00, 'faturada');

ANALYZE sql_semana_22.vendas;
