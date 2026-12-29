# Firestore Rules Tests

Testes automatizados das regras de segurança em `../firestore.rules` usando o emulador local do Firebase e `@firebase/rules-unit-testing`.

## Pré-requisito

O emulador do Cloud Firestore requer **JDK 21 ou superior** instalado e disponível no `PATH`.

## Como executar (após configurar os testes na Fase 0)

```powershell
# Na pasta firebase/
firebase emulators:exec --only auth,firestore "npm --prefix rules-tests test"
```
