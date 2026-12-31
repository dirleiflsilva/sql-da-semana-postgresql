-- Posição de títulos em 31/12/2026; pagamentos sintéticos da integração.
INSERT INTO sql_semana_23.titulos VALUES
    (1,  100.00, 'ativo'),
    (2,  200.00, 'ativo'),
    (3,  300.00, 'ativo'),
    (4,  150.00, 'ativo'),
    (5,  100.00, 'ativo'),
    (6,  120.00, 'cancelado'),
    (7,   80.00, 'ativo'),
    (8,   50.00, 'ativo'),
    (9,   75.00, 'ativo'),
    (10, 120.00, 'cancelado');

INSERT INTO sql_semana_23.pagamentos VALUES
    (101,   1, '2026-12-01 10:00:00-03', 100.00, 'confirmado'),
    (102,   3, '2026-12-02 10:00:00-03', 100.00, 'confirmado'),
    (103,   4, '2026-12-03 10:00:00-03', 200.00, 'confirmado'),
    (104,   5, '2026-12-04 10:00:00-03',  40.00, 'confirmado'),
    (105,   5, '2026-12-05 10:00:00-03',  60.00, 'confirmado'),
    (106,   5, '2026-12-06 10:00:00-03',  50.00, 'cancelado'),
    (107,   6, '2026-12-07 10:00:00-03', 120.00, 'confirmado'),
    (108,   7, '2026-12-08 10:00:00-03',  80.00, 'cancelado'),
    (109,   8, '2027-01-01 00:00:00-03',  50.00, 'confirmado'),
    (110,   9, '2026-11-30 23:59:59-03',  75.00, 'confirmado'),
    (111, 999, '2026-12-31 23:59:59-03',  40.00, 'confirmado'),
    (112, 998, '2026-12-10 10:00:00-03',  30.00, 'cancelado'),
    (113,   1, '2026-12-11 10:00:00-03',  20.00, 'cancelado'),
    (114,   2, '2027-01-01 00:00:00-03', 200.00, 'confirmado');

ANALYZE sql_semana_23.titulos;
ANALYZE sql_semana_23.pagamentos;
