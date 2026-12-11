# Episódio 20 — Índices parciais e filtros seletivos

## Objetivo

Consultar as dez pendências mais antigas de uma empresa em uma fila de 100.000 tarefas. Compare os planos antes e depois de criar um índice parcial, diferencie o predicado das chaves e observe consultas parametrizadas com planos genéricos e customizados.

O laboratório acompanha o artigo [SQL da Semana 20 — Índices parciais e filtros seletivos](https://dfls.eti.br/posts/sql-da-semana-20-indices-parciais-filtros-seletivos/). O registro local está em [planos-observados.txt](planos-observados.txt).

A massa reproduz o post: dez empresas, 1.000 tarefas pendentes e 99.000 concluídas, inicialmente com cem pendências por empresa. O predicado das pendentes conserva 1% da tabela; combinado com a empresa 3, conserva 0,1%, antes do `LIMIT`. São tabelas próprias e dados sintéticos no schema `sql_semana_20`. Selecionar as tarefas não as reserva para um worker concorrente.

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
| `02-dados.sql` | Carrega a massa, coleta estatísticas e prepara a consulta e a função de validação |
| `03-consultas.sql` | Compara planos, testa parâmetros e marca a tarefa 3 como concluída |
| `04-exercicio.sql` | Apresenta os três exercícios com gabaritos e um índice candidato para concluídas |
| `05-validacao.sql` | Confere massa, resultados, índices e limpeza após `ROLLBACK` |

**Execute os cinco arquivos em ordem, na mesma conexão.** O primeiro abre uma transação e o último a desfaz. Não use `--single-transaction`, uma transação externa, `COMMIT` entre etapas ou uma conexão por arquivo. Em clientes gráficos, evite commits automáticos entre arquivos.

```bash
docker compose exec postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -U postgres -d sql_da_semana
```

Dentro do `psql`:

```psql
\timing on
\i /sql-da-semana/20-indices-parciais-filtros-seletivos/01-tabelas.sql
\i /sql-da-semana/20-indices-parciais-filtros-seletivos/02-dados.sql
\i /sql-da-semana/20-indices-parciais-filtros-seletivos/03-consultas.sql
\i /sql-da-semana/20-indices-parciais-filtros-seletivos/04-exercicio.sql
\i /sql-da-semana/20-indices-parciais-filtros-seletivos/05-validacao.sql
```

Execução não interativa com registro dos planos e validações:

```bash
docker compose exec -T postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -U postgres -d sql_da_semana \
  -c 'SELECT version(); SHOW plan_cache_mode; SHOW random_page_cost; SHOW work_mem; SHOW max_parallel_workers_per_gather;' \
  -f /sql-da-semana/20-indices-parciais-filtros-seletivos/01-tabelas.sql \
  -f /sql-da-semana/20-indices-parciais-filtros-seletivos/02-dados.sql \
  -f /sql-da-semana/20-indices-parciais-filtros-seletivos/03-consultas.sql \
  -f /sql-da-semana/20-indices-parciais-filtros-seletivos/04-exercicio.sql \
  -f /sql-da-semana/20-indices-parciais-filtros-seletivos/05-validacao.sql \
  > /tmp/episodio-20-planos.txt 2>&1
```

Em outro cliente SQL, execute os arquivos locais na mesma conexão e ordem. Os scripts SQL não usam metacomandos do `psql`.

O schema precisa estar livre. Se já existir, o roteiro falha sem removê-lo. Em caso de erro ou interrupção, execute `ROLLBACK` na mesma conexão e recomece por 01. Encerrar a conexão também reverte a transação aberta e remove seus prepared statements. Ao concluir normalmente, nenhum objeto ou dado do episódio permanece; os dois prepared statements são desalocados explicitamente em 03, pois `ROLLBACK` não os remove.

## Roteiro de leitura

1. Em 02, confira a distribuição por situação e empresa.
2. Em 03, registre o plano inicial e compare com o da mesma consulta após criar o índice. Observe filtros, nós, linhas, buffers e a ordenação.
3. Separe `WHERE situacao = 'pendente'`, que escolhe o subconjunto, de `(empresa_id, criada_em, tarefa_id)`, que organiza as entradas. A igualdade por empresa permite percorrer as pendências na ordem solicitada. `descricao` não está no índice; o exemplo precisa acessar a tabela.
4. Compare os filtros mais amplos: eles admitem concluídas e não podem depender apenas do índice das pendentes para encontrar todas as linhas elegíveis.
5. Observe o literal de situação no primeiro prepared statement e o parâmetro no segundo. No plano genérico, a empresa pode variar sem perder o predicado literal; a situação parametrizada precisa admitir também concluídas. O plano customizado pode considerar o valor conhecido. Em `auto`, a escolha depende da política de custos, portanto parametrizar não implica sempre perder o índice.
6. Após concluir a tarefa 3, confira que a lista começa em 13 e termina em 103. Não há reconstrução manual do índice.
7. Antes de executar 04, tente resolver os exercícios do post. A empresa 7 continua começando em 7, 17 e 27. Ordenar apenas pelo ID pede outra ordem ao planejador, mesmo que os horários desta massa cresçam junto com os IDs.

| Etapa | IDs esperados, na ordem |
|---|---|
| Empresa 3 antes da atualização, com ou sem índice | 3, 13, 23, 33, 43, 53, 63, 73, 83, 93 |
| Empresa 3 após concluir a tarefa 3 | 13, 23, 33, 43, 53, 63, 73, 83, 93, 103 |
| Empresa 7 | 7, 17, 27, 37, 47, 57, 67, 77, 87, 97 |
| Concluídas da empresa 3 antes da atualização | 1003, 1013, 1023, 1033, 1043, 1053, 1063, 1073, 1083, 1093 |
| Concluídas da empresa 3 após a atualização | 3, 1003, 1013, 1023, 1033, 1043, 1053, 1063, 1073, 1083 |

O terceiro exercício acrescenta um B-tree parcial sobre as concluídas com as mesmas chaves. Ele indexa quase toda a tabela e atende à consulta proposta com busca e ordenação. Avalie sua frequência e o custo nas escritas antes de adotar esse candidato em uma aplicação.

## Resultados observados e limites

Executado em **10/12/2026**, no **PostgreSQL 16.14** do Compose, com `ON_ERROR_STOP=1`. Nenhum método de acesso foi forçado. Apenas a política de planos preparados foi alterada localmente para isolar o experimento.

| Consulta | Plano observado |
|---|---|
| Pendências da empresa 3, antes do índice | `Seq Scan` e `Sort` |
| Mesma consulta após o índice | `Index Scan` no índice parcial, sem `Sort` |
| Empresa 3 sem filtro de situação ou admitindo as duas situações | `Seq Scan` e `Sort` |
| Plano genérico: situação literal, empresa parametrizada | `Index Scan` no índice parcial |
| Plano genérico: situação e empresa parametrizadas | `Seq Scan` e `Sort` |
| Plano customizado: situação pendente | `Index Scan` no índice parcial |
| Pendências da empresa 7 | `Index Scan` no índice parcial, sem `Sort` |
| Pendências da empresa 3 ordenadas apenas por ID | `Bitmap Heap Scan`, `Bitmap Index Scan` e `Sort` |
| Concluídas antes do índice candidato | `Seq Scan` e `Sort` |
| Concluídas após o índice candidato | `Index Scan` no índice das concluídas, sem `Sort` |

Na execução registrada, o índice das pendentes ocupou 56 kB e o das concluídas 3944 kB. São estruturas sobre subconjuntos de tamanhos diferentes. Índices, estatísticas, nós, buffers e tempos podem variar entre ambientes. O roteiro não exige um plano físico específico para aprovar os resultados.

A carga, as validações e a criação dos índices já acessam as páginas; o registro não representa cache frio. `EXPLAIN ANALYZE` executa a consulta e adiciona instrumentação. Não some buffers ou tempos entre pais e filhos, nem interprete `shared read` como prova de acesso físico ao dispositivo. Este laboratório não mede throughput, concorrência, bloat ou custo de manutenção nas escritas e não define um percentual universal para adotar índices parciais.

O índice é mantido pelas escritas; versões antigas e espaço físico seguem as regras de MVCC e vacuum. Se as pendências crescerem, reavalie planos e distribuição. Em produção, planeje a criação separadamente: `CREATE INDEX` pode bloquear escritas; `CREATE INDEX CONCURRENTLY` não pode executar dentro da transação deste roteiro. Um predicado de janela móvel baseado em `now()` não atende à exigência de imutabilidade.

## Validação

A função temporária confere os IDs na ordem de retorno antes e depois do índice, nos planos preparados e após a atualização. O arquivo 05 compara todas as colunas e a multiplicidade das 100.000 tarefas com a massa esperada, incluindo a mudança da tarefa 3, usando `EXCEPT ALL` nas duas direções. Também confere os três exercícios, as chaves e predicados dos dois índices B-tree, a desalocação dos prepared statements e a remoção do schema, das views e da função após `ROLLBACK`.

O roteiro completo passou duas vezes, ambas com código **0**. No teste de falha, alterar somente a descrição da tarefa 100000 antes de 05 fez a validação terminar com código **3** e `ERROR: Massa divergente: tarefas`. Essa alteração não muda os IDs das consultas: o teste confirma a conferência da linha completa. Após o encerramento da conexão, a ausência do schema foi confirmada em outra conexão antes da reexecução bem-sucedida.

A execução bem-sucedida termina com:

```text
NOTICE:  Validação do episódio 20 concluída com sucesso.
```

## Referências

- [PostgreSQL 16 — Índices parciais](https://www.postgresql.org/docs/16/indexes-partial.html)
- [PostgreSQL 16 — Índices multicoluna](https://www.postgresql.org/docs/16/indexes-multicolumn.html)
- [PostgreSQL 16 — EXPLAIN](https://www.postgresql.org/docs/16/using-explain.html)
- [PostgreSQL 16 — PREPARE](https://www.postgresql.org/docs/16/sql-prepare.html)
- [PostgreSQL 16 — CREATE INDEX](https://www.postgresql.org/docs/16/sql-createindex.html)
