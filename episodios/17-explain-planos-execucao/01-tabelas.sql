-- Execute 01 a 05, em ordem, na MESMA conexão, sem transação externa.
-- O schema deve estar livre: não removemos objetos preexistentes.
BEGIN;

CREATE SCHEMA sql_semana_17;

CREATE TABLE sql_semana_17.pedidos (
    pedido_id   integer PRIMARY KEY,
    situacao    text NOT NULL,
    valor_total numeric(12, 2) NOT NULL
);
