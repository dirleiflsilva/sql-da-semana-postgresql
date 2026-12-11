-- Execute 01 a 05 em ordem, na mesma conexão, sem transação externa.
-- O schema precisa estar livre; nenhum objeto existente será removido.
BEGIN;

CREATE SCHEMA sql_semana_20;

CREATE TABLE sql_semana_20.tarefas (
    tarefa_id integer PRIMARY KEY,
    empresa_id integer NOT NULL,
    situacao text NOT NULL CHECK (situacao IN ('pendente', 'concluida')),
    criada_em timestamp without time zone NOT NULL,
    descricao text NOT NULL
);
