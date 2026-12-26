-- Execute 01 a 05 em ordem, na mesma conexão. O schema precisa estar livre.
BEGIN;

CREATE SCHEMA sql_semana_22;

CREATE TABLE sql_semana_22.vendas (
    venda_id integer PRIMARY KEY,
    emitida_em date NOT NULL,
    filial text NOT NULL,
    canal text,
    valor numeric(12, 2) NOT NULL CHECK (valor > 0),
    situacao text NOT NULL
        CHECK (situacao IN ('faturada', 'cancelada'))
);
