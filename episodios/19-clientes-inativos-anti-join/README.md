# Episódio 19 — Clientes inativos com anti-join

## Objetivo

Resolver o desafio de encontrar clientes sem compras concluídas em uma janela usando `NOT EXISTS` e `LEFT JOIN ... IS NULL`. Comparar os resultados com `NOT IN` diante de um identificador nulo, conferir os limites temporais e experimentar quatro variações da regra.

O laboratório acompanha o post [SQL da Semana #19 — Desafio SQL: encontrar clientes inativos com anti-join](https://dfls.eti.br/posts/sql-da-semana-19-clientes-inativos-anti-join/), publicado em 03/12/2026. O registro da execução está em [validacao-observada.txt](validacao-observada.txt).

## Regra do desafio

A referência é **01/12/2026 às 00:00**. A janela vai de **01/09/2026 às 00:00, inclusive, até 01/12/2026 às 00:00, exclusive**. Ela representa três meses de calendário, não uma duração fixa de noventa dias.

Retorne uma linha por cliente, com identificador e nome, em ordem de identificador, atendendo simultaneamente a:

1. Cadastro anterior ao início da janela.
2. Ausência de pedidos com situação `concluido` dentro da janela.

Pedidos pendentes e cancelados não contam como compra. Clientes sem pedidos podem entrar se o cadastro for elegível. Uma compra exatamente na referência fica fora desta análise histórica.

São nove clientes e onze pedidos sintéticos no schema `sql_semana_19`, sem acesso a tabelas de ERP. Os horários usam `timestamp without time zone` e representam o mesmo relógio de negócio. Para aplicações com fusos, defina o fuso do relatório e use tipos e limites coerentes com ele. O relatório considera a situação armazenada e a data `realizado_em`; não reconstrói qual era a situação dos pedidos na referência. Isso exigiria histórico de eventos ou vigências.

## Preparação e execução

Use o PostgreSQL 16 do Compose. Na raiz do repositório:

```bash
cp -n .env.example .env
docker compose up -d
docker compose ps
```

| Arquivo | Finalidade |
|---|---|
| `01-tabelas.sql` | Abre a transação e cria schema e tabelas sem remover objetos existentes |
| `02-dados.sql` | Carrega a massa do artigo e coleta estatísticas |
| `03-consultas.sql` | Apresenta o desafio, as duas soluções, `NOT IN` incorreto e corrigido, índice candidato e planos |
| `04-exercicio.sql` | Resolve quatro variações independentes da regra |
| `05-validacao.sql` | Executa 14 verificações e encerra com `ROLLBACK`, conferindo a remoção dos objetos |

**Execute os cinco arquivos na ordem, na mesma conexão.** Não use `--single-transaction`, uma transação externa, `COMMIT` entre arquivos ou uma conexão por arquivo. Em clientes gráficos, evite commits automáticos entre etapas. Os scripts usam SQL e PL/pgSQL, sem comandos exclusivos do `psql`.

```bash
docker compose exec postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -U postgres -d sql_da_semana
```

Dentro do `psql`:

```psql
\i /sql-da-semana/19-clientes-inativos-anti-join/01-tabelas.sql
\i /sql-da-semana/19-clientes-inativos-anti-join/02-dados.sql
\i /sql-da-semana/19-clientes-inativos-anti-join/03-consultas.sql
\i /sql-da-semana/19-clientes-inativos-anti-join/04-exercicio.sql
\i /sql-da-semana/19-clientes-inativos-anti-join/05-validacao.sql
```

Execução não interativa com registro:

```bash
docker compose exec -T postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -U postgres -d sql_da_semana \
  -c 'SELECT version();' \
  -f /sql-da-semana/19-clientes-inativos-anti-join/01-tabelas.sql \
  -f /sql-da-semana/19-clientes-inativos-anti-join/02-dados.sql \
  -f /sql-da-semana/19-clientes-inativos-anti-join/03-consultas.sql \
  -f /sql-da-semana/19-clientes-inativos-anti-join/04-exercicio.sql \
  -f /sql-da-semana/19-clientes-inativos-anti-join/05-validacao.sql \
  > /tmp/episodio-19-validacao.txt 2>&1
```

O schema precisa estar livre. Se já existir, o roteiro falha sem removê-lo. Em caso de erro ou interrupção, execute `ROLLBACK` na mesma conexão e recomece por 01. Encerrar a conexão também reverte a transação aberta. Ao concluir, nenhum objeto ou dado deste roteiro permanece.

## Resultados e leitura

Tente escrever a solução antes de executar 03. As consultas são guardadas em views temporárias para que 05 valide as mesmas definições; os `SELECT` de apresentação ordenam explicitamente a saída.

| cliente_id | nome | Motivo da inatividade |
|---:|---|---|
| 1 | Aurora | Compra antiga e pedido pendente na janela |
| 3 | Cedro | Apenas pedido cancelado |
| 4 | Delta | Nenhum pedido |
| 7 | Girassol | Compra exatamente no limite superior exclusivo |

Brisa comprou exatamente no início, Farol no último instante representado antes do limite e Horizonte tem duas compras concluídas na janela. Os três ficam fora. Estrela e Ipê têm cadastros novos e não pertencem à população elegível.

Em `LEFT JOIN`, os filtros de situação e período ficam no `ON`; `p.pedido_id IS NULL` seleciona a ausência de correspondência porque a chave primária é obrigatória. Mover os filtros dos pedidos para o `WHERE` elimina as linhas sem correspondência.

O pedido 110 tem `cliente_id` nulo. A foreign key permite esse valor porque a coluna não tem `NOT NULL`. A consulta incorreta com `NOT IN` retorna zero linhas; excluir o nulo da subconsulta corrige essa versão porque a chave do cliente externo também é obrigatória. Em `NOT EXISTS`, o pedido sem cliente não satisfaz a igualdade correlacionada.

Uma compra antiga não prova ausência de compras recentes: Horizonte demonstra o erro. Usar `BETWEEN` com os limites do desafio contaria a compra de Girassol no limite superior e o excluiria do resultado de inativos. Terminar em `30/11 23:59:59` perderia a compra de Farol com fração de segundo.

| Variação independente | IDs esperados |
|---|---|
| Incluir cadastros feitos durante a janela | 1, 3, 4, 7, 9 |
| Contar qualquer situação como atividade | 4, 7 |
| Incluir o limite superior | 1, 3, 4 |
| Exigir também alguma compra concluída anterior à janela | 1 |

A primeira variação mantém o cadastro anterior à referência: inclui o início da janela, mas exclui cadastros exatamente na referência ou posteriores.

A última regra distingue quem parou de comprar de quem nunca comprou. Nenhuma variação altera a massa original.

O índice `(cliente_id, situacao, realizado_em)` é um candidato para a igualdade seguida de intervalo. Com nove clientes e onze pedidos, leituras sequenciais podem ser adequadas. Compare os planos de `EXPLAIN (ANALYZE, BUFFERS)` sem exigir nós específicos. Esta massa confere regras e fronteiras; não sustenta um benchmark entre sintaxes. Consulte também o [episódio 17](../17-explain-planos-execucao/).

## Validação observada

Executado em **03/12/2026**, no **PostgreSQL 16.14**, com `ON_ERROR_STOP=1`. As 14 verificações cobrem as duas tabelas completas, os oito resultados, o índice candidato, o efeito de retirar o pedido nulo, os limites do cadastro e a limpeza após `ROLLBACK`. As comparações de resultados incluem nomes e multiplicidade com `EXCEPT ALL` nas duas direções, detectando também duplicações. Os testes do pedido nulo e dos cadastros no início da janela, na referência e no futuro usam savepoints e restauram a massa antes do rollback final. A limpeza confere a ausência do schema, das oito views e da função temporária.

O roteiro completo passou com código **0**. Em um teste de falha, alterar o nome do cliente 1 depois da carga fez a validação terminar com código **3** e `ERROR: Massa divergente: clientes`. O encerramento da conexão reverteu a alteração e os objetos; a ausência do schema foi confirmada em outra conexão.

A execução bem-sucedida termina com:

```text
NOTICE:  Validação do episódio 19 concluída com sucesso (14 verificações).
```

## Referências

- [PostgreSQL 16 — EXISTS](https://www.postgresql.org/docs/16/functions-subquery.html#FUNCTIONS-SUBQUERY-EXISTS)
- [PostgreSQL 16 — NOT IN e valores nulos](https://www.postgresql.org/docs/16/functions-subquery.html#FUNCTIONS-SUBQUERY-NOT-IN)
- [PostgreSQL 16 — Joined Tables](https://www.postgresql.org/docs/16/queries-table-expressions.html#QUERIES-JOIN)
