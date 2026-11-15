# Episódio 17 — EXPLAIN: começando a ler planos de execução

## Objetivo

Ler a árvore de um plano, distinguir custo de tempo e comparar linhas estimadas e reais, filtros, buffers e alternativas de acesso antes e depois de criar um índice.

O laboratório acompanha o artigo **SQL da Semana 17 — EXPLAIN: começando a ler planos de execução**, previsto para **20/11/2026**, com slug `sql-da-semana-17-explain-planos-execucao`. Na implementação do laboratório, o artigo ainda é um rascunho local com planos ilustrativos; os planos reais deste laboratório estão em [planos-observados.txt](planos-observados.txt).

Os dados são sintéticos, em tabela própria no schema `sql_semana_17`, sem dependência de ERP. São 100.000 pedidos: 99.900 aprovados e 100 pendentes, com IDs múltiplos de mil, todos no valor de `10.00`. Os pendentes estão espalhados entre os demais pedidos. Não é um benchmark nem uma recomendação de índice para produção.

## Preparação e execução

Use o PostgreSQL 16 do Compose. Na raiz do repositório:

```bash
cp -n .env.example .env
docker compose up -d
docker compose ps
```

| Arquivo | Finalidade |
|---|---|
| `01-tabelas.sql` | Abre a transação e cria schema e tabela, sem apagar objetos existentes |
| `02-dados.sql` | Carrega os pedidos, coleta estatísticas e mostra a distribuição |
| `03-consultas.sql` | Plano estimado, duas execuções antes e depois do índice simples e consulta dos aprovados |
| `04-exercicio.sql` | Hipótese e solução com índice composto; restaura o índice simples via savepoint |
| `05-validacao.sql` | Confere dados, resultados e cardinalidade executada; encerra com `ROLLBACK` e verifica a remoção do schema |

**Execute os cinco arquivos na mesma conexão, em ordem.** O primeiro abre uma transação que permanece aberta até o último. Não use `--single-transaction`, uma transação externa ou uma conexão diferente por arquivo. Em clientes gráficos, execute os comandos de controle de transação como escritos e evite commits automáticos entre os arquivos.

```bash
docker compose exec postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -U postgres -d sql_da_semana
```

Dentro do `psql`:

```psql
\i /sql-da-semana/17-explain-planos-execucao/01-tabelas.sql
\i /sql-da-semana/17-explain-planos-execucao/02-dados.sql
\i /sql-da-semana/17-explain-planos-execucao/03-consultas.sql
\i /sql-da-semana/17-explain-planos-execucao/04-exercicio.sql
\i /sql-da-semana/17-explain-planos-execucao/05-validacao.sql
```

Execução não interativa, salvando os planos e as mensagens de validação:

```bash
docker compose exec -T postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -U postgres -d sql_da_semana \
  -c 'SELECT version(); SHOW shared_buffers; SHOW random_page_cost; SHOW seq_page_cost; SHOW work_mem; SHOW max_parallel_workers_per_gather;' \
  -f /sql-da-semana/17-explain-planos-execucao/01-tabelas.sql \
  -f /sql-da-semana/17-explain-planos-execucao/02-dados.sql \
  -f /sql-da-semana/17-explain-planos-execucao/03-consultas.sql \
  -f /sql-da-semana/17-explain-planos-execucao/04-exercicio.sql \
  -f /sql-da-semana/17-explain-planos-execucao/05-validacao.sql \
  > /tmp/episodio-17-planos.txt 2>&1
```

O schema precisa estar livre. Se já existir, o roteiro falha sem removê-lo. Se interromper a prática, execute `ROLLBACK` na mesma conexão antes de recomeçar desde 01; encerrar a conexão também reverte uma transação aberta. Ao concluir, nenhum objeto ou dado deste episódio permanece. Não execute `COMMIT` entre as etapas.

## Roteiro de leitura

1. Confira a distribuição e estime quantas linhas a consulta deve devolver.
2. No plano sem `ANALYZE`, acompanhe o fluxo dos filhos para o pai: acesso e filtro, depois ordenação, se houver. `rows` estima a saída do nó; `width` estima bytes por linha. Os custos são unidades do modelo, não milissegundos.
3. Com `EXPLAIN (ANALYZE, BUFFERS)`, a consulta é executada. Compare `rows` estimadas com `actual rows`, observe `loops` e quantas linhas foram descartadas. Com vários loops, tempos e linhas são médias por execução.
4. Depois do índice simples, procure `Index Cond` e filtros restantes. O índice em `situacao` não garante ordem por `pedido_id`; pode continuar havendo `Sort`.
5. Compare a consulta dos aprovados: ela retorna quase toda a tabela. Explique o plano observado, inclusive uma eventual escolha da chave primária para atender à ordenação.
6. Antes de executar 04, escreva a hipótese para `(situacao, pedido_id)`. Observe se desaparece o `Sort` e se isso altera buffers ou tempos. A escolha continua sendo do otimizador.

`shared hit` conta acessos encontrados no cache compartilhado; `shared read` conta leituras para esse cache e não prova acesso ao disco físico. Buffers não são linhas nem necessariamente blocos distintos. Custos, tempos e buffers dos pais incluem trabalho dos filhos: não some esses valores entre todos os nós.

A carga, o `ANALYZE` e a criação de índices já visitam dados. As execuções registradas não são medições de cache frio. A instrumentação tem custo, e `Execution Time` não mede toda a latência do cliente. Duas repetições ajudam a observar variação, mas não demonstram ganho estável.

## Resultados observados e validação

Executado em **15/11/2026**, com **PostgreSQL 16.14**, imagem `postgres:16` do Compose. O registro completo inclui versão, parâmetros selecionados, planos, resultados e mensagens de validação. Nenhum tipo de acesso foi forçado.

| Consulta | Plano observado | Saída | Buffers do nó raiz |
|---|---|---:|---|
| Pendentes, antes do índice, primeira execução | `Sort → Seq Scan` | 100 | `shared hit=637` |
| Pendentes, índice simples, primeira execução | `Sort → Index Scan` | 100 | `shared hit=100 read=2` |
| Pendentes, índice simples, repetição | `Sort → Index Scan` | 100 | `shared hit=102` |
| Aprovados, índice simples presente | `Index Scan` pela chave primária, com filtro | 99.900 | `shared hit=912` |
| Pendentes, desafio com índice composto | `Index Scan`, sem `Sort` | 100 | `shared hit=100 read=4` |

A leitura sequencial descartou 99.900 linhas. Para os aprovados, a chave primária entregou a ordem e o filtro descartou 100 linhas. O índice composto removeu o `Sort` nesta execução, mas isso não garante menor tempo: confira as condições e os números completos no registro. Custos, estimativas, nós, buffers e tempos podem mudar em outro ambiente.

A validação compara a massa completa por diferença nas duas direções com `EXCEPT ALL`, confere a distribuição, os valores e a ordem dos 100 pendentes antes e depois dos índices, a restauração do desafio e `Actual Rows`/`Actual Loops` no plano JSON. Ao final, verifica a ausência do schema após `ROLLBACK`. Não exige um nó específico, estatísticas exatas nem um limite de tempo.

O roteiro completo foi executado duas vezes desde 01, ambas com código **0**. Também foi testada a falha explícita: após 04, alterar o valor do pedido 1000 para `11.00` fez 05 terminar com código **3** e `ERROR: Massa divergente: IDs, situações, valores ou cardinalidade`. O encerramento da conexão reverteu a alteração e os objetos; a ausência do schema foi conferida em nova conexão.

A execução bem-sucedida termina com:

```text
NOTICE:  Validação do episódio 17 concluída com sucesso.
```

## Referências

- [PostgreSQL 16 — Using EXPLAIN](https://www.postgresql.org/docs/16/using-explain.html)
- [PostgreSQL 16 — EXPLAIN](https://www.postgresql.org/docs/16/sql-explain.html)
- [PostgreSQL 16 — ANALYZE](https://www.postgresql.org/docs/16/sql-analyze.html)
- [PostgreSQL 16 — Examining Index Usage](https://www.postgresql.org/docs/16/indexes-examine.html)
