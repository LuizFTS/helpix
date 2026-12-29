# Helpix CSV Migration Tool

Ferramenta CLI em Go para importar o histórico da aba `DB` (exportada em CSV) para o Cloud Firestore usando o Admin SDK.

## Segurança

- **Nunca** coloque a chave de conta de serviço (`*service-account*.json` ou `*firebase-adminsdk*.json`) dentro deste repositório.
- Aponte `GOOGLE_APPLICATION_CREDENTIALS` (veja `.env.example`) para o arquivo fora do Git na sua máquina.

## Fluxo planejado (Fase 1)

1. Exportar a aba `DB` em CSV após desmesclar células e resolver fórmulas.
2. Executar em modo de simulação (dry-run) para gerar relatório de linhas rejeitadas e totais por mês/banco.
3. Importar com ID determinístico por linha (idempotente) e validar os totais até o centavo.

## Uso

1. Copie `config.example.json` para `config.json`. `columns` já segue o cabeçalho exportado da aba `DB`. Em `installmentTotals`, informe por descrição o total de parcelas que faltar na planilha; em `accounts`, dá para acrescentar `dueDay` (dia do vencimento).
2. Simule e depois grave:

```powershell
go run . -csv db.csv                                   # só relatório
go run . -csv db.csv -expected totais.csv              # confere com a planilha
go run . -csv db.csv -expected totais.csv -commit -project SEU_PROJETO -uid SEU_UID
```

O status não vem da planilha: meses anteriores ao atual entram como `paid`, os demais como `pending`, e valor zero como `planned`. Use `-paid-before AAAA-MM` para fixar outro mês de corte.

Linhas sem descrição e com valor zero são ignoradas e listadas no relatório.

`totais.csv` tem as colunas `competencia;banco;total`, por exemplo `2026-12;NUBANK;660,23`.

`-commit` só grava sem linhas rejeitadas e com todos os totais batendo. Rodar de novo não duplica, mas **sobrescreve** os lançamentos importados: não repita depois de começar a editá-los no app.
