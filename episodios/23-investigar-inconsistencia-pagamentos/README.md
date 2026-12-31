# Episódio 23 — Investigar inconsistência em pagamentos

## Objetivo

Investigar divergências entre títulos e pagamentos com agregação, `FULL JOIN` e `CASE`, entregando uma linha por referência, inclusive quando um dos lados está ausente.

O laboratório acompanha o rascunho [SQL da Semana #23 — Desafio SQL: investigar inconsistência em pagamentos](https://dfls.eti.br/posts/sql-da-semana-23-investigar-inconsistencia-pagamentos/), com publicação prevista para **31/12/2026**. A massa original e sintética contém dez títulos e catorze pagamentos no schema `sql_semana_23`.

Os títulos representam a posição de fechamento de **31/12/2026**. Considere somente pagamentos confirmados em instantes **anteriores a 01/01/2027 às 00:00, UTC−03:00**, sem limite inferior. O pagamento de novembro também participa. Valores são positivos, em reais, sem juros, descontos, estornos ou conversão de moeda.

## Preparação e execução

Use o PostgreSQL 16 do Compose. Na raiz do repositório:

```bash
cp -n .env.example .env
docker compose up -d
docker compose ps
```

| Arquivo | Finalidade |
|---|---|
| `01-tabelas.sql` | Abre a transação, define o deslocamento UTC−03:00 e cria schema e tabelas |
| `02-dados.sql` | Carrega os dez títulos e catorze pagamentos e coleta estatísticas |
| `03-consultas.sql` | Cria a view de conciliação e mostra alertas e posição completa |
| `04-exercicio.sql` | Resolve as três variações, restaurando os dados ao final |
| `05-validacao.sql` | Executa 12 verificações e encerra com `ROLLBACK` |

**Execute os cinco arquivos em ordem, na mesma conexão.** Não use `--single-transaction`, transação externa, `COMMIT` entre etapas ou uma conexão por arquivo. Em clientes gráficos, evite commits automáticos entre etapas. Os scripts usam SQL e PL/pgSQL, sem metacomandos exclusivos do `psql`.

```bash
docker compose exec postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -P null=NULL -U postgres -d sql_da_semana
```

Dentro do `psql`:

```psql
\i /sql-da-semana/23-investigar-inconsistencia-pagamentos/01-tabelas.sql
\i /sql-da-semana/23-investigar-inconsistencia-pagamentos/02-dados.sql
\i /sql-da-semana/23-investigar-inconsistencia-pagamentos/03-consultas.sql
\i /sql-da-semana/23-investigar-inconsistencia-pagamentos/04-exercicio.sql
\i /sql-da-semana/23-investigar-inconsistencia-pagamentos/05-validacao.sql
```

A opção `-P null=NULL` torna os nulos visíveis. Execução não interativa com registro:

```bash
docker compose exec -T postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -P null=NULL -U postgres -d sql_da_semana \
  -c 'SELECT version();' \
  -f /sql-da-semana/23-investigar-inconsistencia-pagamentos/01-tabelas.sql \
  -f /sql-da-semana/23-investigar-inconsistencia-pagamentos/02-dados.sql \
  -f /sql-da-semana/23-investigar-inconsistencia-pagamentos/03-consultas.sql \
  -f /sql-da-semana/23-investigar-inconsistencia-pagamentos/04-exercicio.sql \
  -f /sql-da-semana/23-investigar-inconsistencia-pagamentos/05-validacao.sql \
  > /tmp/episodio-23-validacao.txt 2>&1
```

O schema precisa estar livre. Se já existir, o roteiro falha sem removê-lo. Em caso de erro, execute `ROLLBACK` na mesma conexão e recomece por 01. Encerrar a conexão também desfaz a transação aberta. Ao concluir, nenhum objeto ou dado do exercício permanece.

A ausência de chave estrangeira em `pagamentos.titulo_id` é intencional: a tabela simula uma entrada de integração ainda não conciliada, com referências ausentes a diagnosticar. Esse desenho não recomenda retirar integridade referencial de um modelo transacional.

## Desafio e resultado esperado

Antes de executar 03, tente retornar valor do título, quantidade de pagamentos elegíveis, total pago, saldo e motivo. Classifique nesta ordem: pagamento sem título; título cancelado com pagamento; título ativo sem pagamento; pagamento parcial; pagamento a maior. Títulos ativos quitados e cancelados sem pagamento ficam fora dos alertas.

| Título | Valor do título | Quantidade | Total pago | Saldo | Motivo |
|---:|---:|---:|---:|---:|---|
| 2 | 200.00 | 0 | 0.00 | 200.00 | titulo_sem_pagamento |
| 3 | 300.00 | 1 | 100.00 | 200.00 | pagamento_parcial |
| 4 | 150.00 | 1 | 200.00 | -50.00 | pagamento_a_maior |
| 6 | 120.00 | 1 | 120.00 | 0.00 | titulo_cancelado_com_pagamento |
| 7 | 80.00 | 0 | 0.00 | 80.00 | titulo_sem_pagamento |
| 8 | 50.00 | 0 | 0.00 | 50.00 | titulo_sem_pagamento |
| 999 | NULL | 1 | 40.00 | NULL | pagamento_sem_titulo |

`NULL` representa nulo SQL. Há **onze referências conciliadas e sete alertas**. Os oito pagamentos elegíveis totalizam **735.00**. Os títulos 1, 5 e 9 estão quitados; o 10 está cancelado sem pagamento. A referência 998 só tem pagamento cancelado e não entra na conciliação.

A view comum `conciliacao` nomeia a consulta sem armazenar resultados. Primeiro, a CTE `pagos` filtra e agrega os pagamentos por título. Isso evita repetir o valor do título 5, que tem dois pagamentos. `SUM(DISTINCT valor)` não resolve multiplicação de linhas: pagamentos legítimos podem ter o mesmo valor.

O `FULL JOIN` preserva ausências dos dois lados. O filtro de pagamentos ocorre antes do join; aplicá-lo no `WHERE` após um outer join pode eliminar linhas sem correspondência. `titulo_encontrado` usa a chave primária para reconhecer a ausência do título.

Sem pagamento elegível, quantidade e total recebem zero. Sem título, valor e saldo permanecem nulos, pois falta a obrigação de referência. A prioridade do `CASE` sinaliza o título 6 mesmo com saldo zero. Em um título cancelado, o saldo aritmético não representa cobrança devida.

O título 7 só tem pagamento cancelado. Os pagamentos dos títulos 2 e 8 estão exatamente no corte e ficam fora. O título 9 é quitado pelo pagamento de novembro. Um alerta pede investigação; pagamento parcial pode ser legítimo e não prova erro ou fraude.

## Exercícios

Tente resolver após 03, antes dos gabaritos de 04. As variações são independentes:

1. Troque `FULL JOIN` por `LEFT JOIN` partindo dos títulos. A referência 999 desaparece e restam **seis alertas**. Qual pergunta deixa de ser respondida?
2. Troque `<` por `<=` no corte. Os títulos 2 e 8 passam a quitados e restam **cinco alertas**. Essa alteração muda a posição temporal do relatório.
3. Altere o pagamento 105 de 60.00 para 40.00. O título 5 passa a parcial: quantidade **2**, total **80.00**, saldo **20.00**. São **oito alertas**. Compare com `SUM(DISTINCT valor)`, que resulta em 40.00.

As duas primeiras variações usam views temporárias. A terceira usa `SAVEPOINT` e restaura os dados antes de 05. As verificações de tabelas vazias também restauram a massa antes do `ROLLBACK` final.

## Validação observada

Executado em **31/12/2026**, no **PostgreSQL 16.14** do Compose, com `ON_ERROR_STOP=1`, terminando com código **0**. O registro completo está em [validacao-observada.txt](validacao-observada.txt).

As 12 verificações cobrem as duas massas completas, as onze referências com todos os indicadores, os sete alertas, conservação de quantidade e valor elegíveis, as três variações, ausência de pagamentos, ambas as tabelas vazias, ausência de títulos e remoção dos objetos após rollback. As comparações de conjuntos usam `EXCEPT ALL` nas duas direções.

No teste de falha, alterar o pagamento cancelado 112 de 30.00 para 31.00 antes de 05 encerrou o roteiro com código **3** e `ERROR: Validação divergente: massa completa de pagamentos`. Esse pagamento está fora do relatório: a validação confere também a massa excluída. Após encerrar a conexão com erro, outra conexão confirmou a ausência do schema.

A execução bem-sucedida termina com:

```text
NOTICE:  Validação do episódio 23 concluída com sucesso (12 verificações).
```

A massa confere a lógica e não mede desempenho. Em uma integração real, defina a chave completa de conciliação e regras de idempotência, estornos e tolerâncias. O exercício usa a posição e as situações fornecidas; não reconstrói mudanças históricas nem o instante de recebimento pela integração.

## Para continuar

- [Episódio 17 — EXPLAIN: planos de execução](../17-explain-planos-execucao/)
- [Episódio 19 — Clientes inativos com anti-join](../19-clientes-inativos-anti-join/)
- [Episódio 22 — Agregações com GROUPING SETS](../22-agregacoes-grouping-sets/)
