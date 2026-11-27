# Episódio 18 — Índices GIN: quando fazem sentido em JSONB

## Objetivo

Comparar filtros de contenção em JSONB antes e depois de criar GIN, substituir `jsonb_ops` por `jsonb_path_ops` e investigar um B-tree por expressão para igualdade sobre um texto extraído do documento.

O laboratório acompanha o artigo [SQL da Semana 18 — Índices GIN: quando fazem sentido em JSONB](https://dfls.eti.br/posts/sql-da-semana-18-indices-gin-jsonb/). Os planos reais da execução local estão em [planos-observados.txt](planos-observados.txt).

São 100.000 documentos sintéticos em uma tabela própria no schema `sql_semana_18`. Há 100 documentos com evento de cancelamento e situação `cancelado`, cujos IDs são múltiplos de mil; os outros 99.900 têm situação `autorizado`. A associação entre situação e evento foi criada para o exercício. O modelo não reproduz leiaute fiscal oficial nem acessa tabelas do Protheus.

## Preparação e execução

Use o PostgreSQL 16 do Compose. Na raiz do repositório:

```bash
cp -n .env.example .env
docker compose up -d
docker compose ps
```

| Arquivo | Finalidade |
|---|---|
| `01-tabelas.sql` | Abre a transação e cria schema e tabela sem remover objetos existentes |
| `02-dados.sql` | Carrega documentos, coleta estatísticas, mostra a distribuição e prepara a validação dos filtros |
| `03-consultas.sql` | Compara os filtros raro e comum sem índice secundário e com GIN `jsonb_ops` |
| `04-exercicio.sql` | Propõe hipóteses e compara `jsonb_path_ops` e B-tree por expressão, substituindo um índice por vez |
| `05-validacao.sql` | Confere a massa completa, os resultados e a cardinalidade executada; encerra com `ROLLBACK` e verifica a remoção do schema |

**Execute os cinco arquivos em ordem, na mesma conexão.** O primeiro abre uma transação e o último a desfaz. Não use `--single-transaction`, uma transação externa, `COMMIT` entre etapas ou uma conexão por arquivo. Em clientes gráficos, evite commits automáticos entre os arquivos.

```bash
docker compose exec postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -U postgres -d sql_da_semana
```

Dentro do `psql`, ative a medição dos comandos, inclusive da construção dos índices:

```psql
\timing on
\i /sql-da-semana/18-indices-gin-jsonb/01-tabelas.sql
\i /sql-da-semana/18-indices-gin-jsonb/02-dados.sql
\i /sql-da-semana/18-indices-gin-jsonb/03-consultas.sql
\i /sql-da-semana/18-indices-gin-jsonb/04-exercicio.sql
\i /sql-da-semana/18-indices-gin-jsonb/05-validacao.sql
```

Execução não interativa com registro dos planos, parâmetros, tempos dos comandos e validações:

```bash
docker compose exec -T postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -U postgres -d sql_da_semana \
  -c '\timing on' \
  -c 'SELECT version(); SHOW shared_buffers; SHOW random_page_cost; SHOW seq_page_cost; SHOW work_mem; SHOW max_parallel_workers_per_gather; SHOW default_statistics_target; SHOW gin_pending_list_limit;' \
  -f /sql-da-semana/18-indices-gin-jsonb/01-tabelas.sql \
  -f /sql-da-semana/18-indices-gin-jsonb/02-dados.sql \
  -f /sql-da-semana/18-indices-gin-jsonb/03-consultas.sql \
  -f /sql-da-semana/18-indices-gin-jsonb/04-exercicio.sql \
  -f /sql-da-semana/18-indices-gin-jsonb/05-validacao.sql \
  > /tmp/episodio-18-planos.txt 2>&1
```

Em outro cliente SQL, execute os arquivos locais na mesma ordem e conexão. Os scripts SQL não dependem de comandos exclusivos do `psql`; use a medição de duração oferecida pelo cliente.

O schema precisa estar livre. Se já existir, o roteiro falha sem removê-lo. Em caso de erro ou interrupção, execute `ROLLBACK` na mesma conexão e recomece por 01. Encerrar a conexão também reverte a transação aberta. Ao concluir, nenhum objeto ou dado do episódio permanece.

## Roteiro de leitura

1. Confira as quantidades: cancelamento aparece em 0,1% dos documentos, enquanto `autorizado` aparece em 99,9%.
2. Em 03, compare as duas execuções de cada filtro antes e depois do GIN padrão. Observe estimativas, linhas reais, buffers e nós escolhidos.
3. No filtro raro, procure `Bitmap Index Scan`, `Bitmap Heap Scan`, `Recheck Cond` e blocos `exact` ou `lossy`, quando exibidos. No filtro comum, avalie por que uma leitura sequencial pode continuar sendo escolhida.
4. Antes de executar 04, anote suas hipóteses sobre plano, tamanho e adequação dos índices às expressões. A solução está no próprio arquivo.
5. Compare `jsonb_path_ops` com `jsonb_ops` para a mesma contenção. O roteiro mantém somente um índice secundário por vez para identificar a alternativa disponível.
6. Compare a igualdade `metadados ->> 'situacao' = 'cancelado'` consigo mesma: primeiro com o GIN sobre o documento, depois com B-tree sobre a expressão e novas estatísticas. A mudança inclui o `ANALYZE`, que coleta estatísticas para a expressão indexada.

| Classe GIN | Operadores indexáveis |
|---|---|
| `jsonb_ops` (padrão) | `@>`, `?`, `?\|`, `?&`, `@?`, `@@` |
| `jsonb_path_ops` | `@>`, `@?`, `@@` |

`jsonb_path_ops` combina caminho e valor; não atende a `?` e não produz entradas para estruturas sem valores, como `{"a":{}}`. O suporte a operadores JSONPath não garante extração de condições seletivas para qualquer caminho. Consulte a documentação de indexação de JSONB nas referências.

O GIN sobre o documento não atende automaticamente à igualdade sobre o texto extraído. O B-tree é um candidato para essa expressão específica. Os filtros por evento e por situação retornam os mesmos IDs somente pela construção desta massa; em uma integração real, histórico de eventos e situação atual podem divergir.

## Resultados observados e limites

Executado em **21/11/2026**, com **PostgreSQL 16.14**, imagem `postgres:16` do Compose. Nenhum método de acesso foi forçado. O registro completo inclui versão, parâmetros selecionados, duas execuções de cada consulta, tamanhos, duração dos comandos e mensagens de validação.

| Consulta e índice disponível | Plano observado | Linhas reais | Buffers do nó raiz, primeira execução |
|---|---|---:|---|
| Evento raro, sem índice secundário | `Seq Scan` | 100 | `shared hit=2440` |
| Evento raro, GIN `jsonb_ops` | `Bitmap Heap Scan → Bitmap Index Scan` | 100 | `shared hit=166` |
| Autorizados, GIN `jsonb_ops` | `Seq Scan` | 99.900 | `shared hit=2440` |
| Evento raro, GIN `jsonb_path_ops` | `Bitmap Heap Scan → Bitmap Index Scan` | 100 | `shared hit=104` |
| Situação como texto, GIN `jsonb_path_ops` | `Seq Scan` | 100 | `shared hit=2440` |
| Situação como texto, B-tree por expressão | `Index Scan` | 100 | `shared hit=100 read=2` |

| Índice | Tamanho observado | Duração do `CREATE INDEX` nesta execução |
|---|---:|---:|
| GIN `jsonb_ops` | 8408 kB | 600,573 ms |
| GIN `jsonb_path_ops` | 5976 kB | 208,674 ms |
| B-tree por expressão | 704 kB | 48,207 ms |

Nesta execução, os dois GIN reduziram os buffers acessados para o evento raro; o GIN não foi escolhido para o filtro que retorna quase tudo. Ambos os bitmaps visitaram 100 blocos de heap `exact`. A estimativa do filtro raro foi de 10 linhas, frente a 100 reais: a presença do índice não eliminou o erro de estimativa.

A carga, as validações dos resultados, o `ANALYZE` e a construção dos índices já visitam as páginas. As medições usam cache previamente acessado. `shared read` não prova leitura física no dispositivo, pois há cache do sistema operacional; buffers também não equivalem a linhas nem necessariamente a blocos distintos. Não some buffers ou tempos entre pais e filhos. `cost` usa unidades do modelo do otimizador, enquanto `Execution Time` é uma duração instrumentada no servidor.

As duas execuções ajudam a observar variação, mas não demonstram ganho estável. O B-tree atende a outra pergunta e indexa somente uma expressão, por isso seu tamanho e tempo não devem ser tratados como uma competição equivalente com os índices do documento inteiro. Nós, estimativas, buffers, tamanhos e tempos podem mudar em outro ambiente.

Este roteiro mede consultas e construção dos índices. Não mede o custo de manter índices em inserções e atualizações, limpeza da lista pendente do GIN ou autovacuum. Uma avaliação de escrita exige rodadas independentes com a mesma carga inicial e os mesmos lotes para cada alternativa. Se o atributo participar de regras estáveis, restrições ou relacionamentos, avalie também uma coluna relacional.

## Validação

A função temporária compara os IDs ordenados dos três filtros com os esperados sem índice secundário e após cada índice. O script final compara todos os documentos e IDs por `EXCEPT ALL` nas duas direções, verifica os índices restantes, confere `Actual Rows` e `Actual Loops` do plano JSON e confirma a ausência do schema após o rollback. A validação não exige nós, custos, estimativas ou tempos específicos.

O roteiro completo foi executado duas vezes desde 01, ambas com código **0**. No teste de falha, alterar apenas `origem` no documento 1000 após a carga fez a validação final terminar com código **3** e `ERROR: Massa divergente: IDs, documentos ou cardinalidade`. Esse campo não muda os três filtros: o teste confirma a conferência do documento completo. O encerramento da conexão reverteu os objetos e a alteração; a ausência do schema foi confirmada em nova conexão.

A execução bem-sucedida termina com:

```text
NOTICE:  Validação do episódio 18 concluída com sucesso.
```

## Referências

- [PostgreSQL 16 — Introdução ao GIN](https://www.postgresql.org/docs/16/gin-intro.html)
- [PostgreSQL 16 — Classes de operadores GIN](https://www.postgresql.org/docs/16/gin-builtin-opclasses.html)
- [PostgreSQL 16 — Indexação de JSONB](https://www.postgresql.org/docs/16/datatype-json.html#JSON-INDEXING)
- [PostgreSQL 16 — Índices por expressão](https://www.postgresql.org/docs/16/indexes-expressional.html)
- [PostgreSQL 16 — Using EXPLAIN](https://www.postgresql.org/docs/16/using-explain.html)
- [PostgreSQL 16 — Implementação e fastupdate do GIN](https://www.postgresql.org/docs/16/gin-implementation.html#GIN-FAST-UPDATE)
