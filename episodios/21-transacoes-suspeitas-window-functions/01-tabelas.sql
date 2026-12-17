-- Execute 01 a 05 em ordem, na mesma conexão. O schema precisa estar livre.
BEGIN;
SET LOCAL TIME ZONE INTERVAL '-03:00' HOUR TO MINUTE;

CREATE SCHEMA sql_semana_21;

CREATE TABLE sql_semana_21.transacoes (
    transacao_id integer PRIMARY KEY,
    conta_id     integer NOT NULL,
    ocorrida_em  timestamptz NOT NULL,
    valor        numeric(12, 2) NOT NULL CHECK (valor > 0),
    situacao     text NOT NULL
        CHECK (situacao IN ('aprovada', 'cancelada'))
);

