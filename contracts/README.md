# Contracts

Contratos compartilhados entre os apps desktop (TypeScript) e mobile (Dart).

- `schemas/`: JSON Schemas das coleções e entidades do domínio (`transactions`, `accounts`, `categories`, `installmentPlans`, `recurrences`).
- `test-cases/`: fixtures em JSON com casos de teste dos cálculos puros de domínio. Tanto a suíte Vitest (`apps/desktop/frontend`) quanto a suíte `flutter test` (`apps/mobile`) devem executar os mesmos casos para evitar divergência entre as implementações.

## Formato dos casos

Cada arquivo de `test-cases/` é uma lista de `{ fn, name, input, expected }`. `fn` é o nome da função de domínio, igual em TypeScript e em Dart. Um caso novo passa a valer para os dois apps sem mexer nos executores.
