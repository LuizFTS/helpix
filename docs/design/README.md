# Design

Fonte: projeto **Helpix** no Stitch, design system "Helpix - Design System".

Os tokens (cores, raios, tipografia) estão em dois lugares, que devem mudar juntos:

- Desktop: `apps/desktop/frontend/src/index.css` (`@theme`)
- Android: `apps/mobile/lib/core/theme/theme.dart`

Fontes: Instrument Serif para valores e Nunito Sans para o resto. Ambas (licença OFL) vão embutidas nos apps, que funcionam offline.

| Tela no Stitch | Implementação |
| --- | --- |
| Início | `apps/mobile/lib/features/dashboard/home_page.dart` |
| Novo lançamento | `apps/mobile/lib/features/transactions/transaction_sheet.dart` |
| Itaú · Dezembro 2026 | `apps/mobile/lib/features/cards/cards_page.dart` |
| Visão geral | `apps/mobile/lib/features/dashboard/overview_page.dart` |
| Início Desktop | `apps/desktop/frontend/src/features/dashboard/DashboardPage.tsx` |
| Lançamentos Desktop | `apps/desktop/frontend/src/features/transactions/TransactionsPage.tsx` |

O desktop também tem Cartões, Visão geral e Configurações, sem tela própria no Stitch, montadas com os mesmos componentes.
