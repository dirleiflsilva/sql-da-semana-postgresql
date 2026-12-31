-- Execute 01 a 05 em ordem, na mesma conexão. O schema precisa estar livre.
BEGIN;
SET LOCAL TIME ZONE INTERVAL '-03:00' HOUR TO MINUTE;

CREATE SCHEMA sql_semana_23;

CREATE TABLE sql_semana_23.titulos (
    titulo_id integer PRIMARY KEY,
    valor numeric(12, 2) NOT NULL CHECK (valor > 0),
    situacao text NOT NULL CHECK (situacao IN ('ativo', 'cancelado'))
);

CREATE TABLE sql_semana_23.pagamentos (
    pagamento_id integer PRIMARY KEY,
    titulo_id integer NOT NULL,
    ocorrido_em timestamptz NOT NULL,
    valor numeric(12, 2) NOT NULL CHECK (valor > 0),
    situacao text NOT NULL CHECK (situacao IN ('confirmado', 'cancelado'))
);

-- A ausência de FK é intencional: a integração pode trazer referências sem título.
