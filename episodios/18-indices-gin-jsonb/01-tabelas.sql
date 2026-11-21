-- Execute 01 a 05 na mesma conexão, sem transação externa.
-- O schema deve estar livre; nenhum objeto preexistente será removido.
BEGIN;

CREATE SCHEMA sql_semana_18;

CREATE TABLE sql_semana_18.documentos (
    documento_id integer PRIMARY KEY,
    metadados    jsonb NOT NULL,
    CHECK (jsonb_typeof(metadados) = 'object')
);

