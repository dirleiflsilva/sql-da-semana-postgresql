# Episódio 22 — Agregações com GROUPING SETS

## Objetivo

Calcular faturamento por filial e canal, subtotais por filial e total geral com `GROUPING SETS`. Usar `GROUPING()` para distinguir o canal nulo armazenado do campo omitido por um subtotal.

O laboratório acompanha o post [SQL da Semana #22 — Dica SQL: agregações com GROUPING SETS](https://dfls.eti.br/posts/sql-da-semana-22-agregacoes-grouping-sets/), com publicação prevista para **24/12/2026**. A massa contém as nove vendas sintéticas do artigo no schema `sql_semana_22`.

O relatório considera somente vendas faturadas de dezembro de 2026, de **01/12 inclusive a 01/01/2027 exclusive**. Cada linha representa uma venda de valor positivo em reais. A venda 4 tem canal desconhecido; a 7 está cancelada; 8 e 9 estão fora do período.

## Preparação e execução

Use o PostgreSQL 16 do Compose. Na raiz do repositório:

```bash
cp -n .env.example .env
docker compose up -d
docker compose ps
```

| Arquivo | Finalidade |
|---|---|
| `01-tabelas.sql` | Abre a transação e cria schema e tabela |
| `02-dados.sql` | Carrega as nove vendas e coleta estatísticas |
| `03-consultas.sql` | Mostra o resumo, rótulos, soma indevida, alternativas e plano |
| `04-exercicio.sql` | Resolve as três variações do post, sem alterar os dados |
| `05-validacao.sql` | Executa 12 verificações, incluindo limpeza após `ROLLBACK` |

**Execute os cinco arquivos em ordem, na mesma conexão.** Não use `--single-transaction`, transação externa, `COMMIT` entre arquivos ou uma conexão por arquivo. Em clientes gráficos, evite commits automáticos entre etapas. Os scripts usam SQL e PL/pgSQL, sem metacomandos exclusivos do `psql`.

```bash
docker compose exec postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -P null=NULL -U postgres -d sql_da_semana
```

Dentro do `psql`:

```psql
\i /sql-da-semana/22-agregacoes-grouping-sets/01-tabelas.sql
\i /sql-da-semana/22-agregacoes-grouping-sets/02-dados.sql
\i /sql-da-semana/22-agregacoes-grouping-sets/03-consultas.sql
\i /sql-da-semana/22-agregacoes-grouping-sets/04-exercicio.sql
\i /sql-da-semana/22-agregacoes-grouping-sets/05-validacao.sql
```

A opção `-P null=NULL` torna os nulos visíveis na saída do `psql`.

Execução não interativa com registro:

```bash
docker compose exec -T postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -P null=NULL -U postgres -d sql_da_semana \
  -c 'SELECT version();' \
  -f /sql-da-semana/22-agregacoes-grouping-sets/01-tabelas.sql \
  -f /sql-da-semana/22-agregacoes-grouping-sets/02-dados.sql \
  -f /sql-da-semana/22-agregacoes-grouping-sets/03-consultas.sql \
  -f /sql-da-semana/22-agregacoes-grouping-sets/04-exercicio.sql \
  -f /sql-da-semana/22-agregacoes-grouping-sets/05-validacao.sql \
  > /tmp/episodio-22-validacao.txt 2>&1
```

O schema precisa estar livre. Se já existir, o roteiro falha sem removê-lo. Em caso de erro, execute `ROLLBACK` na mesma conexão e recomece por 01. Encerrar a conexão também desfaz a transação aberta. Ao concluir, nenhum objeto ou dado do exercício permanece.

## Resultados e leitura

A view comum `base` nomeia o recorte sem armazená-lo. A view `resumo` declara `(filial, canal)`, `(filial)` e `()`. As views temporárias guardam as consultas comparadas pela validação.

| Filial | Canal | Nível | Quantidade | Faturamento |
|---|---|---:|---:|---:|
| 01 | loja | 0 | 2 | 250.00 |
| 01 | online | 0 | 1 | 200.00 |
| 01 | NULL | 0 | 1 | 50.00 |
| 01 | NULL | 1 | 4 | 500.00 |
| 02 | loja | 0 | 1 | 300.00 |
| 02 | online | 0 | 1 | 400.00 |
| 02 | NULL | 1 | 2 | 700.00 |
| NULL | NULL | 3 | 6 | 1200.00 |

`NULL` na tabela representa nulo SQL. Em `GROUPING(filial, canal)`, o argumento à direita ocupa o bit menos significativo. Nível **0** identifica detalhe, **1** indica canal omitido e **3** indica ambas as dimensões omitidas. O detalhe de 50.00 continua no nível 0, mesmo com canal nulo. Aplicar apenas `coalesce(canal, 'Todos os canais')` confundiria esse dado com o subtotal.

Os rótulos usam primeiro o nível e depois tratam o canal desconhecido. A ordenação usa as chaves originais e `NULLS LAST`; o agrupamento sozinho não garante ordem. Em exportações, preserve também o nível e as chaves originais, disponíveis em `resumo` e na view temporária de rótulos.

Somar todos os níveis resulta em **3600.00**, pois cada venda participa três vezes. Filtrar `nivel = 3` retorna o total correto: **6 vendas e 1200.00**. Para ticket médio, calcule `sum(valor) / count(*)` em cada agrupamento; a média simples das médias dos canais não pondera a quantidade de vendas.

## Exercícios

Tente resolver após 03, antes de executar os gabaritos de 04. As variações são independentes.

1. Acrescente `(canal)`. Surgem três linhas de nível 2: loja com **550.00** e 3 vendas, online com **600.00** e 2 vendas e canal nulo com **50.00** e 1 venda. A saída completa tem **11 linhas**. Trate também o nível 2 ao adaptar os rótulos.
2. Filtre a filial 01 antes da agregação. O resultado tem **5 linhas**; o total geral desse recorte é **500.00**, com quantidade **4**.
3. Use fevereiro de 2027, sem vendas na massa. `()` produz uma linha de nível 3 com `count(*) = 0` e `sum(valor) = NULL`. A consulta adicional demonstra o contrato alternativo de apresentar zero com `coalesce`.

`ROLLUP(filial, canal)` equivale aos três agrupamentos originais. `CUBE(filial, canal)` equivale aos quatro do primeiro exercício. As comparações com essas alternativas e `UNION ALL` preservam multiplicidade.

## Validação observada

Executado em **20/12/2026**, no **PostgreSQL 16.14** do Compose, com `ON_ERROR_STOP=1`. O registro completo está em [validacao-observada.txt](validacao-observada.txt). O roteiro terminou com código **0**.

As 12 verificações cobrem a massa completa, os IDs do recorte, as oito linhas do resumo, os rótulos, equivalência com `UNION ALL` e `ROLLUP`, soma indevida e total correto, as onze linhas por canal, equivalência com `CUBE`, filtro por filial, entrada vazia e ausência dos objetos após rollback. As comparações de conjuntos usam `EXCEPT ALL` nas duas direções.

No teste de falha, alterar a venda 8 de 900.00 para 901.00 antes de 05 encerrou o roteiro com código **3** e `ERROR: Validação divergente: massa completa de vendas`. Essa venda está fora do relatório: o teste confirma a conferência da massa além do resumo. Após encerrar a conexão com erro, outra conexão confirmou a ausência do schema.

A execução bem-sucedida termina com:

```text
NOTICE:  Validação do episódio 22 concluída com sucesso (12 verificações).
```

O `EXPLAIN (ANALYZE, BUFFERS)` executa a consulta sobre nove linhas para leitura do plano. Essa massa confere semântica e não constitui benchmark. Compare filtros, volume e agrupamentos representativos antes de concluir sobre desempenho frente a `UNION ALL`.

## Para continuar

- [Episódio 02 — FILTER](../02-filter/)
- [Episódio 17 — EXPLAIN: planos de execução](../17-explain-planos-execucao/)
