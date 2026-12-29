<div align="center">
  <img src="docs/design/helpix-simbolo.svg" alt="Helpix" width="72" />
  <h1>Helpix</h1>
  <p>Controle financeiro pessoal para <strong>Desktop (Windows)</strong> e <strong>Android</strong>, com sincronização em tempo real e funcionamento offline via Cloud Firestore.</p>
  <p>
    <img src="https://img.shields.io/badge/Go-1.26+-00ADD8?style=flat-square&logo=go&logoColor=white" alt="Go 1.26+" />
    <img src="https://img.shields.io/badge/Wails-v3-DF0000?style=flat-square" alt="Wails v3" />
    <img src="https://img.shields.io/badge/React-18%20%2B%20TypeScript-3178C6?style=flat-square&logo=react&logoColor=white" alt="React 18 + TypeScript" />
    <img src="https://img.shields.io/badge/Tailwind%20CSS-v4-06B6D4?style=flat-square&logo=tailwindcss&logoColor=white" alt="Tailwind CSS v4" />
    <img src="https://img.shields.io/badge/Flutter-Android-02569B?style=flat-square&logo=flutter&logoColor=white" alt="Flutter Android" />
    <img src="https://img.shields.io/badge/Firebase-Auth%20%2B%20Firestore-FFCA28?style=flat-square&logo=firebase&logoColor=black" alt="Firebase" />
  </p>
</div>

---

## Visão geral

O **Helpix** substitui planilhas manuais de finanças pessoais por dois aplicativos sincronizados sobre o mesmo banco de dados no **Cloud Firestore**, com foco em simplicidade, confiabilidade dos cálculos em centavos inteiros e operação offline.

### Funcionalidades

#### Desktop (Windows — Wails v3 + React)
- **Janela frameless customizada** (`TitleBar.tsx`) com visual integrado ao design system.
- **Resumo financeiro (Início):** indicadores do mês (Entradas com variação em relação ao mês anterior, Despesas, Saldo e Restante a pagar), cartões por banco com progresso de pagamento e lista de vencimentos pendentes.
- **Cartões e contas:** visualização detalhada por conta/banco/empréstimo, filtros (*Todos*, *Pendentes*, *Pagos*, *Parcelados*), busca instantânea, baixa individual e botão *Marcar tudo como pago*.
- **Lançamentos:** tabela completa com busca e filtros (conta, categoria, status), painel lateral de edição, criação de avulsos/parcelados/recorrentes, **ações em massa** (categorizar, marcar como pago, excluir) e **importação/exportação CSV** com diálogos nativos do sistema.
- **Visão geral:** gráficos com Recharts (tendência dos últimos 6 meses, projeção de saldo dos próximos 6 meses, despesas por categoria e acompanhamento de empréstimos em andamento).
- **Configurações:** gestão de contas (tipo e dia de vencimento), categorias, logout e **backup completo em JSON**.
- **Modo offline:** aviso automático quando sem conexão; alterações ficam salvas localmente e sincronizam ao reconectar.
- **Autenticação segura:** login com Google pelo navegador do sistema via callback em `localhost` e **PKCE** (sem OAuth em webview).

#### Mobile (Android — Flutter)
- **Cache offline nativo** do Cloud Firestore.
- **Navegação por abas:** *Início*, *Visão geral*, *Cartões* (com detalhe por conta) e *Perfil*, além do botão central **Novo** abrindo o bottom sheet de lançamento.
- **Lançamentos completos:** suporte a receitas, despesas, estornos, parcelamentos e recorrências.
- **Perfil e cadastros:** criação e edição de contas/bancos (tipo e vencimento) e categorias.
- **Login Google** integrado via FlutterFire.

#### Regras de domínio compartilhadas
- **Dinheiro em centavos inteiros** (`amountCents`) para evitar erros de ponto flutuante.
- **Competência (`YYYY-MM`) separada da data** real da compra/pagamento.
- **Entradas independentes de contas:** `type: "income"` com `accountId: null`.
- **Tipos de conta:** `card`, `bank`, `pix` e `loan` (empréstimos aparecem como cartão no resumo e com barra de quitação na visão geral).
- **Estornos e adiantamentos** armazenados com valores negativos.
- **Parcelamentos e recorrências:** parcelas vinculadas por `planId`; recorrências geram ocorrências vinculadas por `recurrenceId`.
- **Status:** `planned` (projeções/valor zero), `pending` e `paid`.
- **Paridade garantida por contratos:** esquemas em JSON Schema e casos de teste compartilhados em `contracts/` executados tanto em **TypeScript (Vitest)** quanto em **Dart (`flutter test`)** e **Go (`go test`)**.

#### Migração de planilha (`tools/migrate`)
- CLI em **Go** usando o **Firebase Admin SDK** (isolado dos apps cliente).
- Mapeamento configurável de colunas CSV (`config.json`).
- Modo de simulação (*dry-run*) com relatório de linhas ignoradas/rejeitadas.
- Reconciliação automática de totais por **mês e banco até o centavo** contra `totais.csv`.
- Gravação **idempotente** com IDs determinísticos por linha.

---

## Arquitetura

```mermaid
flowchart LR
  D[Desktop<br/>Wails v3 + React] --> AU[Firebase Auth]
  A[Android<br/>Flutter] --> AU
  D <--> F[(Cloud Firestore)]
  A <--> F
  M[tools/migrate<br/>CLI em Go] --> F
```

| Camada | Tecnologias | Responsabilidade |
| --- | --- | --- |
| Desktop | Wails v3, Go 1.26+, React 18, TypeScript, Tailwind CSS v4, TanStack Router, Zustand, Recharts | Acesso ao Firestore via SDK JS; serviços nativos em Go para OAuth PKCE e diálogos de arquivo |
| Mobile | Flutter (Android), Dart, FlutterFire, Riverpod, `go_router`, `intl`, `flutter_svg` | App Android offline-first com cache nativo do Firestore |
| Banco & Auth | Cloud Firestore + Firebase Auth (Google) | Dados isolados por `users/{uid}/` com regras de segurança, sem backend próprio (plano Spark) |
| Contratos | JSON Schema (`draft/2020-12`) + fixtures JSON | Garante mesma lógica de domínio em TypeScript, Dart e Go |
| Migração | Go + Firebase Admin SDK | Importação segura e auditável do histórico da planilha |

---

## Estrutura do repositório

```text
helpix/
├── apps/
│   ├── desktop/                  # Wails v3 (Windows)
│   │   ├── main.go
│   │   ├── services/             # Serviços nativos em Go (auth PKCE, arquivos, notificações)
│   │   └── frontend/             # React + TypeScript + Tailwind CSS v4 + Vite
│   │       ├── bindings/         # Gerado pelo Wails v3 (não editar manualmente)
│   │       └── src/
│   │           ├── data/         # Firebase, Auth, repositório Firestore e CSV
│   │           ├── domain/       # Tipos e cálculos puros testados contra contracts/
│   │           └── features/     # dashboard, transactions, cards, settings
│   └── mobile/                   # Flutter (Android)
│       ├── assets/               # Símbolo SVG e fontes OFL embutidas
│       ├── env/                  # dev.json (emulador) e prod.example.json
│       ├── lib/
│       │   ├── core/             # Tema, rotas (go_router) e widgets compartilhados
│       │   ├── data/             # Providers, FirebaseService e repositório
│       │   ├── domain/           # Modelos e calculadores puros
│       │   └── features/         # dashboard, transactions, cards, settings
│       └── test/                 # Testes de widget e contratos compartilhados
├── contracts/
│   ├── schemas/                  # JSON Schema das coleções (helpix.schema.json)
│   └── test-cases/               # Casos de teste compartilhados (money, competence, entries, series, summary)
├── firebase/
│   ├── firebase.json             # Configuração dos emuladores e Firestore
│   ├── firestore.rules           # Regras de segurança (isolamento por uid)
│   ├── firestore.indexes.json
│   └── rules-tests/              # Testes de regras (@firebase/rules-unit-testing) e seed.mjs
├── tools/
│   └── migrate/                  # Importador CSV em Go (Admin SDK fora dos apps)
└── docs/
    ├── plan.md                   # Plano e roadmap do app
    └── design/                   # Símbolo e mapeamento do design system
```

---

## Design System

- **Tipografia:** **Instrument Serif** para valores financeiros e **Nunito Sans** para interface e rótulos. Ambas (licença OFL) são **embutidas** nos aplicativos para funcionamento offline.
- **Tokens sincronizados** em dois arquivos que devem evoluir juntos:
  - Desktop: [apps/desktop/frontend/src/index.css](apps/desktop/frontend/src/index.css) (`@theme`)
  - Android: [apps/mobile/lib/core/theme/theme.dart](apps/mobile/lib/core/theme/theme.dart)
- Mapeamento completo das telas em [docs/design/README.md](docs/design/README.md).

---

## Pré-requisitos

- **Go** 1.26+
- **Wails v3 CLI** (`wails3`)
- **Node.js** e **npm**
- **Flutter** e **Dart** (com Android SDK para compilar o app mobile)
- **Firebase CLI** (`firebase-tools`)
- **JDK 21+** (necessário para rodar os emuladores do Firebase e os testes de regras)

---

## Desenvolvimento local (com emulador Firebase)

Não é necessário criar projeto no Firebase para desenvolver localmente. Use três terminais (com `java` 21+ no `PATH`):

```powershell
# 1. Subir os emuladores de Auth e Firestore (na pasta firebase/)
cd firebase
firebase emulators:start --project demo-helpix --only auth,firestore

# 2. Popular com dados fictícios (outro terminal, na raiz do repositório)
npm --prefix firebase/rules-tests run seed

# 3a. Desktop (na pasta apps/desktop/)
cd apps/desktop
wails3 dev

# 3b. Android (na pasta apps/mobile/, com emulador Android aberto)
cd apps/mobile
flutter run --dart-define-from-file=env/dev.json
```

> **Celular físico:** substitua `EMULATOR_HOST` em `apps/mobile/env/dev.json` pelo IP local do computador e configure `"host": "0.0.0.0"` nos emuladores em `firebase/firebase.json`.

---

## Configuração com Firebase real (Produção)

1. Crie o projeto no Firebase, ative **Cloud Firestore** e **Authentication (Google)** e publique as regras:
   ```powershell
   cd firebase
   firebase deploy --only firestore:rules
   ```
2. **Desktop (Windows):**
   - Registre um app **Web** no Firebase.
   - No Google Cloud do mesmo projeto, crie um cliente OAuth do tipo **App para computador**.
   - Copie [apps/desktop/frontend/.env.example](apps/desktop/frontend/.env.example) para `apps/desktop/frontend/.env.production.local`, preencha as variáveis e execute:
     ```powershell
     cd apps/desktop
     wails3 build
     ```
3. **Android:**
   - Registre o app `com.helpix.helpix` no Firebase com o **SHA-1** da sua chave de assinatura.
   - Copie [apps/mobile/env/prod.example.json](apps/mobile/env/prod.example.json) para `apps/mobile/env/prod.json` (`GOOGLE_SERVER_CLIENT_ID` deve ser o cliente OAuth do tipo **Web**).
   - Gere o APK:
     ```powershell
     cd apps/mobile
     flutter build apk --dart-define-from-file=env/prod.json
     ```
4. **Migração do histórico:** siga o passo a passo em [tools/migrate/README.md](tools/migrate/README.md).

---

## Testes

```powershell
# Desktop — checagem de tipos, domínio e CSV (Vitest)
npm --prefix apps/desktop/frontend run typecheck
npm --prefix apps/desktop/frontend test

# Desktop — login OAuth PKCE (Go)
cd apps/desktop; go test ./services/

# Mobile — domínio, contratos e telas (Flutter)
cd apps/mobile; flutter test

# Migração CSV (Go)
cd tools/migrate; go test ./...

# Regras de segurança do Firestore (requer JDK 21+)
cd firebase; firebase emulators:exec --only firestore --project demo-helpix-rules "npm --prefix rules-tests test"
```

---

## Segurança

Nenhum segredo ou dado pessoal real é versionado. Os seguintes arquivos permanecem **fora do Git** (veja [.gitignore](.gitignore), [apps/mobile/.gitignore](apps/mobile/.gitignore) e [tools/migrate/.gitignore](tools/migrate/.gitignore)):

- Chaves de conta de serviço do Firebase (`*service-account*.json`, `*firebase-adminsdk*.json`) — usadas apenas localmente em `tools/migrate/` via `GOOGLE_APPLICATION_CREDENTIALS`.
- `apps/desktop/frontend/.env.production.local` (template: `.env.example`).
- `apps/mobile/env/prod.json` (template: `prod.example.json`).
- `firebase/.firebaserc` (template: `.firebaserc.example`).
- `tools/migrate/config.json` e quaisquer arquivos `*.csv` (template: `config.example.json`).
- `google-services.json`, `GoogleService-Info.plist`, `*.jks`, `*.keystore` e `key.properties`.

As regras de segurança em [firebase/firestore.rules](firebase/firestore.rules) restringem toda leitura e escrita a `request.auth != null && request.auth.uid == uid`.

---

## Documentação adicional

- [docs/plan.md](docs/plan.md) — Plano do aplicativo, modelo de dados e roadmap
- [docs/design/README.md](docs/design/README.md) — Tokens e mapeamento do design system
- [contracts/README.md](contracts/README.md) — Formato dos contratos e casos de teste compartilhados
- [apps/desktop/README.md](apps/desktop/README.md) — Notas do app Desktop (Wails v3)
- [tools/migrate/README.md](tools/migrate/README.md) — Uso da CLI de migração CSV
- [firebase/rules-tests/README.md](firebase/rules-tests/README.md) — Execução dos testes de regras do Firestore
