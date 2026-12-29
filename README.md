# Helpix

Monorepo do aplicativo de controle financeiro pessoal **Helpix** (Desktop + Android), sincronizado via Cloud Firestore com suporte offline.

Consulte o plano completo em [docs/plan.md](docs/plan.md).

## Estrutura do repositório

```text
helpix/
├── apps/
│   ├── desktop/          # Wails v3 + React + TypeScript + Tailwind
│   │   ├── main.go
│   │   ├── services/     # serviços nativos em Go (auth, arquivos, notificações)
│   │   └── frontend/src/ # React (features, domain, data)
│   └── mobile/           # Flutter (Android) com Riverpod e go_router
│       └── lib/          # core, data, domain, features
├── firebase/             # regras, índices e testes com emulador
├── tools/migrate/        # importador CSV em Go (Admin SDK, fora dos apps)
├── contracts/            # JSON schemas e casos de teste compartilhados
└── docs/                 # plano e referências de design
```

## Pré-requisitos

- **Go** 1.26+
- **Wails v3 CLI** (`wails3`)
- **Node.js** e **npm**
- **Flutter** e **Dart** (para `apps/mobile`)
- **Firebase CLI** (`firebase-tools`)
- **JDK 21+** (necessário para executar os emuladores do Firebase localmente nos testes de regras)

## Segurança

- Nunca comite chaves de conta de serviço (Admin SDK), arquivos `.env` ou credenciais no Git.
- A chave de serviço do Firebase deve ser usada apenas localmente em `tools/migrate/` via `GOOGLE_APPLICATION_CREDENTIALS`.
- Copie os arquivos `.env.example` e `.firebaserc.example` conforme os ambientes forem configurados.
