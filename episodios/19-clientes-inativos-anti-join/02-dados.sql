-- Massa sintética do artigo: nove clientes e onze pedidos.
INSERT INTO sql_semana_19.clientes VALUES
    (1, 'Aurora',    '2026-02-10 09:00:00'),
    (2, 'Brisa',     '2026-01-15 10:00:00'),
    (3, 'Cedro',     '2026-07-20 08:00:00'),
    (4, 'Delta',     '2026-02-01 11:00:00'),
    (5, 'Estrela',   '2026-11-15 12:00:00'),
    (6, 'Farol',     '2026-05-05 09:00:00'),
    (7, 'Girassol',  '2026-03-03 14:00:00'),
    (8, 'Horizonte', '2026-04-10 15:00:00'),
    (9, 'Ipê',       '2026-11-01 10:00:00');

INSERT INTO sql_semana_19.pedidos VALUES
    (101, 1,    '2026-08-31 23:59:59',        'concluido'),
    (102, 2,    '2026-09-01 00:00:00',        'concluido'),
    (103, 3,    '2026-10-10 10:00:00',        'cancelado'),
    (104, 5,    '2026-11-20 14:00:00',        'concluido'),
    (105, 6,    '2026-11-30 23:59:59.999999', 'concluido'),
    (106, 7,    '2026-12-01 00:00:00',        'concluido'),
    (107, 8,    '2026-07-01 10:00:00',        'concluido'),
    (108, 8,    '2026-10-20 11:00:00',        'concluido'),
    (109, 8,    '2026-11-10 16:00:00',        'concluido'),
    (110, NULL, '2026-10-15 12:00:00',        'concluido'),
    (111, 1,    '2026-10-17 09:00:00',        'pendente');

ANALYZE sql_semana_19.clientes;
ANALYZE sql_semana_19.pedidos;
