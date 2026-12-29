# Helpix — Plano do app (desktop + Android)

28 de dezembro de 2026 · Versão 1 para revisão

## Objetivo e escopo

Substituir a planilha `HELPIX_DB` e a visualização em Google Apps Script por um app de controle financeiro pessoal, com os mesmos dados no Android e no desktop, funcionando também offline.

**Na primeira versão:** resumo do mês, resumo por banco com pago e restante, lançamentos (criar, editar, excluir, marcar como pago), parcelamentos, recorrências, projeções e importação da planilha.

**Fica para depois:** integração bancária (Open Finance), leitura de notificações, vários usuários, iOS.

## Arquitetura

```mermaid
flowchart LR
  A[Android - Flutter] --> AU[Firebase Auth]
  D[Desktop - Wails v3 + React] --> AU
  A <--> F[(Cloud Firestore)]
  D <--> F
  M[Script de migração em Go] --> F
```

| Camada | Escolha | Observação |
| --- | --- | --- |
| Desktop | Wails v3, React, TypeScript, Tailwind | A v3 saiu em outubro de 2026 e a v2 está em manutenção. Exige Go 1.26 ou superior. |
| Android | Flutter com FlutterFire | Cache offline nativo do Firestore. |
| Banco | Cloud Firestore | Sincronização em tempo real entre os dois apps. |
| Login | Firebase Auth com Google | Um único usuário no início. |
| Backend próprio | Nenhum no MVP | Sem Cloud Functions, o projeto pode ficar no plano gratuito Spark. |

### Decisões importantes

1. **No desktop, o Firestore é acessado pelo SDK JavaScript no React.** O Go cuida do que é nativo: login, importar e exportar arquivos, bandeja, notificações e backup.
2. **Nunca embutir a chave de conta de serviço (Admin SDK) no app.** Ela ignora as regras de segurança e só deve existir no script de migração, na sua máquina, fora do Git.
3. **Login no desktop pelo navegador do sistema.** O Google bloqueia OAuth em webviews embutidas. O Go abre o navegador, recebe o retorno em `localhost` (com PKCE) e o React conclui com `signInWithCredential`.
4. **Dinheiro em centavos inteiros.** `R$ 7,99` é salvo como `799`, o que evita erros de arredondamento.
5. **Competência separada da data.** O campo `competence` (`2026-12`) define em qual mês o lançamento aparece.

## Modelo de dados

Tudo fica sob `users/{uid}/`.

| Coleção | Campos principais |
| --- | --- |
| `transactions` | `description`, `amountCents`, `type` (`income` ou `expense`), `competence`, `date`, `accountId`, `categoryId`, `status` (`planned`, `pending`, `paid`), `paidAt`, `planId`, `installmentNumber`, `installmentTotal`, `recurrenceId`, `source` |
| `accounts` | `name`, `kind` (`card`, `bank`, `pix`, `loan`), `color`, `dueDay` |
| `categories` | `name`, `icon`, `color` |
| `installmentPlans` | `description`, `total`, `firstCompetence`, `installmentCents`, `accountId` |
| `recurrences` | `description`, `amountCents`, `accountId`, `startCompetence`, `endCompetence` |

### Regras de negócio

- `ENTRADAS` deixa de ser banco e vira `type = income`.
- `EMPRESTIMO` vira uma conta com `kind = loan`, e continua aparecendo como cartão no resumo.
- Estornos e adiantamentos continuam com valor negativo.
- Um parcelamento gera todas as parcelas de uma vez, ligadas pelo `planId`.
- Uma recorrência gera os próximos 24 meses e pode ser editada em “só este” ou “este e os próximos”.
- Projeção com valor `0` entra como `planned`.
- Os totais são calculados no app a partir dos lançamentos do mês. Com cerca de 1.700 linhas no histórico, não é preciso manter resumos pré-calculados.

### Segurança

```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/{document=**} {
      allow read, write: if request.auth != null
                         && request.auth.uid == uid;
    }
  }
}
```

## Migração da planilha

Exportar só a aba `DB` em CSV e importar com um script em Go. As outras abas (`EMPRESTIMO`, `FINANCIAMENTO`, `Página4`) precisam ser analisadas antes; `Cópia de DB` não deve ser importada.

| Problema na planilha | Tratamento |
| --- | --- |
| `DATA` mistura fórmula e texto | Montar `competence` a partir de `ANO` e `MES`, nunca de `DATA`. |
| `GOOGLE AI PRO` travado em `Dec-26` | Resolvido pela regra acima. |
| Células mescladas em `D:E` e `D:F` | Desmesclar antes de exportar. |
| `CATEGORIA` com `FIXA` ou `PARCELA` | Converter em tipo de recorrência e deixar a categoria vazia. |
| Parcelas sem `F` e `G` | Importar como lançamentos avulsos e agrupar depois, com revisão manual. |
| Fórmulas como `=4*2,99` | Exportar o valor calculado. |
| Coluna `J` com `OK` | Desconsiderar na importação. |

O script deve usar um ID determinístico por linha, para poder rodar várias vezes sem duplicar. A migração só está aceita quando o total de **cada mês e banco** bater com a planilha até o centavo.

## Estrutura do repositório

```
helpix/
├── apps/
│   ├── desktop/          # Wails v3
│   │   ├── main.go
│   │   ├── services/     # auth, arquivos, notificações
│   │   └── frontend/src/
│   │       ├── features/ # dashboard, transactions, cards, settings
│   │       ├── domain/   # tipos e cálculos puros
│   │       └── data/     # repositórios Firestore
│   └── mobile/           # Flutter
│       └── lib/
│           ├── features/
│           ├── domain/
│           └── data/
├── firebase/             # regras, índices, testes com emulador
├── tools/migrate/        # importador CSV em Go
├── contracts/            # esquema e casos de teste compartilhados
└── docs/
```

Os cálculos serão escritos duas vezes, em TypeScript e em Dart. Para não divergirem, os dois rodam os mesmos casos de teste em JSON de `contracts/`.

Sugestão de bibliotecas: Riverpod e go\_router no Flutter; TanStack Router, Zustand e Recharts no React.

## Roadmap por fases

A estimativa considera uma pessoa com cerca de 8 a 10 horas por semana e soma **10 a 15 semanas**. É uma referência, a ajustar após a Fase 1.

| Fase | Entrega | Estimativa |
| --- | --- | --- |
| 0. Fundação | Projeto e regras prontos | 1 semana |
| 1. Migração | Histórico no Firestore | 1–2 semanas |
| 2. Android leitura | Consultar o mês no celular | 2–3 semanas |
| 3. Android escrita | Parar de usar a planilha | 3–4 semanas |
| 4. Desktop | Paridade e gestão em massa | 2–3 semanas |
| 5. Extras | Categorias, gráficos, alertas | 1–2 semanas |

### Fase 0 — Fundação

- Criar o monorepo e os projetos Firebase de desenvolvimento e produção.
- Configurar Auth, Firestore, emulador e regras com testes.
- Fechar o design no Stitch e extrair cores, fontes e espaçamentos.

**Pronto quando:** um usuário autenticado lê só os próprios dados no emulador.

### Fase 1 — Migração

- Limpar a aba `DB` e escrever o importador com modo de simulação.
- Gerar relatório de linhas rejeitadas e de totais por mês e banco.

**Pronto quando:** os totais batem com a planilha.

### Fase 2 — Android, somente leitura

- Login, navegação e seletor de mês.
- Total de entradas, variação sobre o mês anterior e resumo por banco.
- Detalhe do banco com a lista de lançamentos.

**Pronto quando:** dezembro de 2026 mostra os mesmos valores da visualização atual.

### Fase 3 — Android, escrita

- Criar, editar, excluir e marcar como pago (item ou fatura inteira).
- Parcelamentos e recorrências.
- Teste offline e sincronização.
- Gerar o APK e instalar direto no aparelho.

**Pronto quando:** um mês inteiro é controlado sem abrir a planilha, que passa a ser apenas arquivo. Não vale a pena sincronizar os dois nos dois sentidos.

### Fase 4 — Desktop

- Login pelo navegador, dashboard e tabela com filtros e edição em linha.
- Edição em massa, útil para categorizar o histórico.
- Exportação CSV e backup local.
- Instalador para o seu sistema operacional.

**Pronto quando:** tudo que se faz no celular também se faz no desktop.

### Fase 5 — Extras

- Categorias, orçamento por categoria e gráficos.
- Projeção de saldo dos próximos meses e quitação de empréstimos.
- Notificações locais de vencimento.

## Riscos

| Risco | Como reduzir |
| --- | --- |
| Manter dois códigos de interface | Fazer o Android primeiro e compartilhar tokens de design e casos de teste. O Flutter também gera desktop, caso o esforço fique alto. |
| Dados errados na migração | Conferência automática de totais e planilha preservada. |
| Perda de dados | Exportação periódica para JSON ou CSV pelo desktop. |
| Login no desktop | Fazer uma prova de conceito já na Fase 0. |

## A confirmar

- [x] De onde vêm os valores de **Pago** e **Restante** na visualização atual? Do status de cada lançamento.
- [x] O `OK` da coluna `J` significa pago, conferido ou outra coisa? Pode ser desconsiderado.
- [ ] O que há nas abas de empréstimo e financiamento que precisa ir para o app?
- [x] Qual é o sistema do desktop: Windows, Linux ou macOS? Só Windows.
- [ ] Enviar o código do Apps Script para validar as regras de cálculo.
