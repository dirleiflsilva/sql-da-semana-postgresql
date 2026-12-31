# SQL da Semana — laboratórios PostgreSQL

Este repositório é o complemento prático da série [SQL da Semana](https://dfls.eti.br/). O objetivo é oferecer um PostgreSQL local e exemplos pequenos para que você execute cada comando manualmente, observe os resultados e experimente variações.

O Compose cria somente o PostgreSQL. Nenhum arquivo SQL é executado durante a inicialização: a prática de entrar no banco e carregar cada etapa faz parte do laboratório.

## Pré-requisitos

- Docker;
- Docker Compose.

Se precisar preparar o PostgreSQL antes de começar, consulte:

- [PostgreSQL com Docker](https://dfls.eti.br/posts/postgresql-reliability-lab-lab-01-ambiente-confiavel-com-docker/);
- [Instalação do PostgreSQL no Windows](https://dfls.eti.br/posts/configurando-postgresql-windows-protheus-desenvolvimento/).

## Episódios disponíveis

| Episódio | Assunto | Laboratório | Artigo |
|---:|---|---|---|
| 01 | `RETURNING` | [episodios/01-returning](episodios/01-returning/) | [SQL da Semana 01](https://dfls.eti.br/posts/sql-da-semana-01-returning-postgresql/) |
| 02 | `FILTER` | [episodios/02-filter](episodios/02-filter/) | [SQL da Semana 02](https://dfls.eti.br/posts/sql-da-semana-02-filter-postgresql/) |
| 03 | `DISTINCT ON` | [episodios/03-distinct-on](episodios/03-distinct-on/) | [SQL da Semana 03](https://dfls.eti.br/posts/sql-da-semana-03-distinct-on-postgresql/) |
| 04 | UPSERT | [episodios/04-upsert](episodios/04-upsert/) | [SQL da Semana 04](https://dfls.eti.br/posts/sql-da-semana-04-upsert-postgresql/) |
| 05 | CTE com `WITH` | [episodios/05-cte](episodios/05-cte/) | [SQL da Semana 05](https://dfls.eti.br/posts/sql-da-semana-05-cte-postgresql/) |
| 06 | Funções de janela | [episodios/06-window-functions](episodios/06-window-functions/) | [SQL da Semana 06](https://dfls.eti.br/posts/sql-da-semana-06-window-functions-postgresql/) |
| 07 | `LATERAL` | [episodios/07-lateral](episodios/07-lateral/) | [SQL da Semana 07](https://dfls.eti.br/posts/sql-da-semana-07-lateral-postgresql/) |
| 08 | `generate_series` | [02 — Database Initialization](https://github.com/dirleiflsilva/postgresql-reliability-lab/tree/main/labs/02-database-initialization) (outro projeto: PostgreSQL Reliability Lab) | [SQL da Semana 08](https://dfls.eti.br/posts/sql-da-semana-08-generate-series-postgresql/) |
| 09 | `JSONB` | [episodios/09-jsonb](episodios/09-jsonb/) | [SQL da Semana 09](https://dfls.eti.br/posts/sql-da-semana-09-jsonb-postgresql/) |
| 10 | Materialized Views | [episodios/10-materialized-views](episodios/10-materialized-views/) | [SQL da Semana 10](https://dfls.eti.br/posts/sql-da-semana-10-materialized-views-postgresql/) |
| 11 | `FOR UPDATE` e controle de concorrência | [episodios/11-for-update](episodios/11-for-update/) | [SQL da Semana 11](https://dfls.eti.br/posts/sql-da-semana-11-for-update-controle-concorrencia/) |
| 12 | `SKIP LOCKED` e fila concorrente | [episodios/12-skip-locked](episodios/12-skip-locked/) | [SQL da Semana 12](https://dfls.eti.br/posts/sql-da-semana-12-skip-locked-fila-processamento-xml/) |
| 13 | Datas textuais, validação e calendário de faturamento | [episodios/13-datas-texto-calendario](episodios/13-datas-texto-calendario/) | [SQL da Semana 13](https://dfls.eti.br/posts/sql-da-semana-13-datas-texto-calendario-faturamento/) |
| 14 | Window Frames: saldos e movimentações acumuladas | [episodios/14-window-frames](episodios/14-window-frames/) | [SQL da Semana 14](https://dfls.eti.br/posts/sql-da-semana-14-window-frames-saldos-movimentacoes-acumuladas/) |
| 15 | Exclusão lógica e filial: modelo inspirado no Protheus | [episodios/15-exclusao-logica-filial](episodios/15-exclusao-logica-filial/) | [SQL da Semana 15](https://dfls.eti.br/posts/sql-da-semana-15-exclusao-logica-filial-modelo-protheus/) |
| 16 | Recursive CTE: estrutura de produtos e detecção de ciclos | [episodios/16-recursive-cte-estrutura-produtos](episodios/16-recursive-cte-estrutura-produtos/) | [SQL da Semana 16](https://dfls.eti.br/posts/sql-da-semana-16-recursive-cte-estrutura-produtos/) |
| 17 | `EXPLAIN`: começando a ler planos de execução | [episodios/17-explain-planos-execucao](episodios/17-explain-planos-execucao/) | [SQL da Semana 17](https://dfls.eti.br/posts/sql-da-semana-17-explain-planos-execucao/) |
| 18 | Índices GIN em JSONB | [episodios/18-indices-gin-jsonb](episodios/18-indices-gin-jsonb/) | [SQL da Semana 18](https://dfls.eti.br/posts/sql-da-semana-18-indices-gin-jsonb/) |
| 19 | Clientes inativos com anti-join | [episodios/19-clientes-inativos-anti-join](episodios/19-clientes-inativos-anti-join/) | [SQL da Semana 19](https://dfls.eti.br/posts/sql-da-semana-19-clientes-inativos-anti-join/) |
| 20 | Índices parciais e filtros seletivos | [episodios/20-indices-parciais-filtros-seletivos](episodios/20-indices-parciais-filtros-seletivos/) | [SQL da Semana 20](https://dfls.eti.br/posts/sql-da-semana-20-indices-parciais-filtros-seletivos/) |
| 21 | Transações suspeitas com Window Functions | [episodios/21-transacoes-suspeitas-window-functions](episodios/21-transacoes-suspeitas-window-functions/) | [SQL da Semana 21](https://dfls.eti.br/posts/sql-da-semana-21-transacoes-suspeitas-window-functions/) |
| 22 | Agregações com `GROUPING SETS` | [episodios/22-agregacoes-grouping-sets](episodios/22-agregacoes-grouping-sets/) | [SQL da Semana 22](https://dfls.eti.br/posts/sql-da-semana-22-agregacoes-grouping-sets/) |
| 23 | Investigar inconsistência em pagamentos | [episodios/23-investigar-inconsistencia-pagamentos](episodios/23-investigar-inconsistencia-pagamentos/) | [SQL da Semana 23 (publicação prevista: 31/12/2026)](https://dfls.eti.br/posts/sql-da-semana-23-investigar-inconsistencia-pagamentos/) |

## Preparar o ambiente

```bash
cp .env.example .env
docker compose up -d
docker compose ps
```

Os valores do `.env.example` destinam-se somente a estudos locais. Entre no `psql` com:

```bash
docker compose exec postgres \
  psql -U postgres -d sql_da_semana
```

Dentro do `psql`, siga o roteiro do `README.md` do episódio desejado. Nos episódios 01 a 11, os três arquivos principais são executados **na ordem numérica**. Por exemplo:

```psql
\i /sql-da-semana/05-cte/01-tabelas.sql
\i /sql-da-semana/05-cte/02-dados.sql
\i /sql-da-semana/05-cte/03-consultas.sql
```

Nos episódios 17 a 23, execute os cinco arquivos de cada roteiro na mesma conexão: `01-tabelas.sql` abre uma transação e `05-validacao.sql` encerra com `ROLLBACK`, removendo os objetos do exercício. Consulte o roteiro do episódio antes de começar.

Use `\q` para sair do `psql`.

Também é possível usar pgAdmin, DBeaver ou outro cliente SQL. Conecte-se a `localhost`, na porta definida por `POSTGRES_PORT` no `.env`, usando o banco, usuário e senha definidos no mesmo arquivo. Nesse caso, abra e execute os arquivos locais na ordem numérica.

## Encerrar ou recomeçar

Para parar o ambiente preservando os dados:

```bash
docker compose down
```

Para apagar os dados e recomeçar do zero:

```bash
docker compose down -v
```

> **Atenção:** `docker compose down -v` remove o volume nomeado e todos os dados dos laboratórios. Essa operação não pode ser desfeita pelo Docker Compose.

Cada episódio também pode ser reiniciado sem apagar o volume. Consulte o `README.md` do episódio; em geral, a reinicialização começa por `01-tabelas.sql`, e alguns episódios oferecem um script específico de restauração.

## Licença

Os exemplos de código são disponibilizados sob a [licença MIT](LICENSE).
