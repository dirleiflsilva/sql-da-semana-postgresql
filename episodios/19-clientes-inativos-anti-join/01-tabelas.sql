-- Execute os cinco arquivos em ordem, na mesma conexão.
-- O schema precisa estar livre; nenhum objeto existente será removido.
BEGIN;

CREATE SCHEMA sql_semana_19;

CREATE TABLE sql_semana_19.clientes (
    cliente_id    integer PRIMARY KEY,
    nome          text NOT NULL,
    cadastrado_em timestamp without time zone NOT NULL
);

CREATE TABLE sql_semana_19.pedidos (
    pedido_id    integer PRIMARY KEY,
    cliente_id   integer REFERENCES sql_semana_19.clientes (cliente_id),
    realizado_em timestamp without time zone NOT NULL,
    situacao     text NOT NULL
        CHECK (situacao IN ('concluido', 'pendente', 'cancelado'))
);

