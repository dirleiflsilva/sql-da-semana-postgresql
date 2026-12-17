# Episódio 21 — Transações suspeitas com Window Functions

## Objetivo

Resolver o desafio de identificar transações candidatas à revisão com `lag()`, `count()` e `sum()`. Preservar cada transação, comparar com a aprovação anterior e calcular uma janela temporal com `RANGE`.

O laboratório acompanha o post [SQL da Semana #21 — Desafio SQL: identificar transações suspeitas com Window Functions](https://dfls.eti.br/posts/sql-da-semana-21-transacoes-suspeitas-window-functions/), com publicação prevista para **17/12/2026**. A massa contém vinte transações sintéticas no schema `sql_semana_21`. Um alerta significa candidato à revisão; as regras isoladas não comprovam fraude.

## Regras do desafio

O relatório cobre **17/12/2026**, das 00:00 inclusive até as 00:00 de 18/12 exclusive, no deslocamento fixo **UTC−03:00**. Os valores são débitos positivos em reais. Considere somente transações `aprovada`, separadas por conta, e sinalize quando pelo menos uma regra for verdadeira:

1. **Repetição rápida:** mesmo valor da aprovação imediatamente anterior, em até 60 segundos inclusive. A sequência usa `(ocorrida_em, transacao_id)`.
2. **Concentração:** pelo menos três aprovações somando R$ 3.000,00 ou mais nos cinco minutos que terminam no instante da transação. Ambos os limites são inclusivos, e todos os eventos com o mesmo timestamp entram.

Retorne uma linha por alerta com ID, conta, instante, valor, quantidade e soma da janela e os dois indicadores booleanos. Ordene por conta, instante e ID.

## Preparação e execução

Use o PostgreSQL 16 do Compose. Na raiz do repositório:

```bash
cp -n .env.example .env
docker compose up -d
docker compose ps
```

| Arquivo | Finalidade |
|---|---|
| `01-tabelas.sql` | Abre a transação, fixa a exibição em UTC−03:00 e cria schema e tabela |
| `02-dados.sql` | Carrega as vinte transações do artigo e coleta estatísticas |
| `03-consultas.sql` | Apresenta a solução, os indicadores de todas as aprovações e um plano |
| `04-exercicio.sql` | Resolve quatro variações independentes, sem alterar os dados |
| `05-validacao.sql` | Executa 16 verificações e encerra com `ROLLBACK`, conferindo a limpeza |

**Execute os cinco arquivos em ordem, na mesma conexão.** Não use `--single-transaction`, uma transação externa, `COMMIT` entre arquivos ou uma conexão por arquivo. Em clientes gráficos, evite commits automáticos entre etapas. Os arquivos usam SQL e PL/pgSQL, sem metacomandos exclusivos do `psql`.

```bash
docker compose exec postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -U postgres -d sql_da_semana
```

Dentro do `psql`:

```psql
\i /sql-da-semana/21-transacoes-suspeitas-window-functions/01-tabelas.sql
\i /sql-da-semana/21-transacoes-suspeitas-window-functions/02-dados.sql
\i /sql-da-semana/21-transacoes-suspeitas-window-functions/03-consultas.sql
\i /sql-da-semana/21-transacoes-suspeitas-window-functions/04-exercicio.sql
\i /sql-da-semana/21-transacoes-suspeitas-window-functions/05-validacao.sql
```

Execução não interativa com registro:

```bash
docker compose exec -T postgres \
  psql -X -v ON_ERROR_STOP=1 -P pager=off -U postgres -d sql_da_semana \
  -c 'SELECT version();' \
  -f /sql-da-semana/21-transacoes-suspeitas-window-functions/01-tabelas.sql \
  -f /sql-da-semana/21-transacoes-suspeitas-window-functions/02-dados.sql \
  -f /sql-da-semana/21-transacoes-suspeitas-window-functions/03-consultas.sql \
  -f /sql-da-semana/21-transacoes-suspeitas-window-functions/04-exercicio.sql \
  -f /sql-da-semana/21-transacoes-suspeitas-window-functions/05-validacao.sql \
  > /tmp/episodio-21-validacao.txt 2>&1
```

O schema precisa estar livre. Se já existir, o roteiro falha sem removê-lo. Em caso de erro, execute `ROLLBACK` na mesma conexão e recomece por 01. Encerrar a conexão também desfaz a transação aberta. Ao concluir, nenhum objeto ou dado do exercício permanece; a configuração local de fuso também é restaurada.

## Resultados e leitura

Tente resolver o desafio após 02, antes de ler o gabarito de 03. A view comum `sql_semana_21.indicadores` permite inspecionar inclusive linhas sem alerta. As views temporárias guardam as consultas usadas pela validação.

| ID | Conta | Quantidade em 5 min | Total em 5 min | Repetição rápida | Concentração |
|---:|---:|---:|---:|:---:|:---:|
| 102 | 1 | 2 | 200.00 | true | false |
| 203 | 2 | 3 | 3000.00 | false | true |
| 302 | 3 | 3 | 3000.00 | false | true |
| 303 | 3 | 3 | 3000.00 | true | true |
| 403 | 4 | 2 | 200.00 | true | false |

O contexto começa em **16/12 às 23:55** para preservar as duas regras na virada do dia. O filtro do relatório vem depois das janelas: a aprovação 101 explica o alerta 102. Um predecessor mais antigo que o contexto não dispararia a regra de até 60 segundos; esse recorte não serve para exibir o último evento anterior a qualquer distância.

`lag()` usa instante e ID para desempatar. A janela temporal ordena somente por instante: `RANGE` com deslocamento exige uma única expressão de ordenação. Todos os pares do instante participam da contagem e da soma; cinco minutos não equivalem às últimas cinco linhas.

Confira especialmente:

- 203 inclui o evento das 10:00 no limite de cinco minutos; 204, um microssegundo depois, perde esse evento e soma 2150.00.
- 302 e 303 compartilham quantidade e soma. Somente 303 repete o predecessor em até um minuto.
- 402 está cancelada e não participa das janelas. 403 repete 401 após exatamente 60 segundos; 404 está a 61 segundos da aprovação anterior.
- 501 não herda o contexto de outra conta. A conta 6 alcança três eventos, mas soma apenas 2700.00.
- 702 está no limite superior exclusivo e fica fora.

| Variação independente | IDs esperados |
|---|---|
| Exigir ambas as regras (`AND`) | 303 |
| Exigir menos de 60 segundos | 102, 203, 302, 303 |
| Elevar o limite de concentração para 3000.01 | 102, 303, 403 |
| Remover o contexto de 16/12 antes das janelas (erro proposital) | 203, 302, 303, 403 |

## Limites da análise

A análise é retrospectiva por instante. A soma de 302 já inclui 303, pois ambos têm o mesmo timestamp. Uma decisão na chegada de cada evento exige definir a ordem de processamento e quais eventos estavam disponíveis. Eventos atrasados podem alterar resultados anteriores; investigar o conhecimento disponível exige registrar também recebimento ou vigência. A situação atual não reconstrói mudanças históricas de aprovação e cancelamento.

O `EXPLAIN (ANALYZE, BUFFERS)` executa a consulta sobre uma massa pequena, adequada para conferir a lógica. Não determina desempenho em produção nem a escolha de índices. Avalie volume, distribuição e filtros representativos, como no [episódio 17](../17-explain-planos-execucao/). Os limites das regras são parâmetros didáticos.

## Validação observada

Reexecutado em **17/12/2026**, no **PostgreSQL 16.14** do Compose, com `ON_ERROR_STOP=1`. O registro completo está em [validacao-observada.txt](validacao-observada.txt).

As 16 verificações cobrem a massa completa, todas as colunas dos cinco alertas, os indicadores de todas as aprovações do dia comparados com uma consulta correlacionada sem funções de janela, fronteiras temporais, pares simultâneos, cancelamento, isolamento de contas, quantidade sem soma suficiente, quatro variações e limpeza após `ROLLBACK`. As comparações da massa, dos alertas e do oráculo usam `EXCEPT ALL` nas duas direções, preservando multiplicidade. As variações conferem os IDs esperados.

O roteiro completo terminou com código **0**. No teste de falha, alterar o valor da transação 501 de 1000.00 para 1001.00 antes de 05 fez a validação terminar com código **3** e `ERROR: Validação divergente: massa completa de transações`. Essa linha não gera alerta: o teste confirma que a validação também confere a massa além do resultado principal. Após encerrar a conexão com erro, a ausência do schema foi confirmada em outra conexão.

A execução bem-sucedida termina com:

```text
NOTICE:  Validação do episódio 21 concluída com sucesso (16 verificações).
```

## Para continuar

- [Episódio 06 — Funções de janela](../06-window-functions/)
- [Episódio 14 — Window Frames](../14-window-frames/)
