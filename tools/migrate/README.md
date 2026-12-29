# Helpix CSV Migration Tool

Ferramenta CLI em Go para importar o histórico da aba `DB` (exportada em CSV) para o Cloud Firestore usando o Admin SDK.

## Segurança

- **Nunca** coloque a chave de conta de serviço (`*service-account*.json` ou `*firebase-adminsdk*.json`) dentro deste repositório.
- Aponte `GOOGLE_APPLICATION_CREDENTIALS` (veja `.env.example`) para o arquivo fora do Git na sua máquina.

## Fluxo planejado (Fase 1)

1. Exportar a aba `DB` em CSV após desmesclar células e resolver fórmulas.
2. Executar em modo de simulação (dry-run) para gerar relatório de linhas rejeitadas e totais por mês/banco.
3. Importar com ID determinístico por linha (idempotente) e validar os totais até o centavo.
