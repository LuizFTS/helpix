import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/cards/cards_page.dart';
import '../../features/dashboard/home_page.dart';
import '../../features/dashboard/overview_page.dart';
import '../../features/settings/profile_page.dart';
import '../../features/transactions/transaction_sheet.dart';
import '../theme/theme.dart';

GoRouter createRouter() => GoRouter(
  routes: [
    StatefulShellRoute.indexedStack(
      builder: (_, _, shell) => _Shell(shell),
      branches: [
        StatefulShellBranch(routes: [GoRoute(path: '/', builder: (_, _) => const HomePage())]),
        StatefulShellBranch(routes: [GoRoute(path: '/visao-geral', builder: (_, _) => const OverviewPage())]),
        StatefulShellBranch(
          routes: [
            GoRoute(
              path: '/cartoes',
              builder: (_, _) => const CardsPage(),
              routes: [
                GoRoute(
                  path: ':id',
                  builder: (_, state) => AccountDetailPage(
                    key: ValueKey(state.pathParameters['id']),
                    accountId: state.pathParameters['id']!,
                  ),
                ),
              ],
            ),
          ],
        ),
        StatefulShellBranch(routes: [GoRoute(path: '/perfil', builder: (_, _) => const ProfilePage())]),
      ],
    ),
  ],
);

class _Shell extends StatelessWidget {
  const _Shell(this.shell);

  final StatefulNavigationShell shell;

  @override
  Widget build(BuildContext context) {
    Widget tab(int index, IconData icon, IconData active, String label) {
      final selected = shell.currentIndex == index;
      final color = selected ? Colors.white : HColors.onInkMuted;
      return Expanded(
        child: Semantics(
          selected: selected,
          button: true,
          child: InkWell(
            onTap: () => shell.goBranch(index, initialLocation: true),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(selected ? active : icon, size: 22, color: color),
                  const SizedBox(height: 4),
                  Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: HText.labelSm.copyWith(color: color)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Scaffold(
      body: shell,
      bottomNavigationBar: Material(
        color: HColors.ink,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        clipBehavior: Clip.antiAlias,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(8),
            child: Row(
              children: [
                tab(0, Icons.home_outlined, Icons.home, 'Início'),
                tab(1, Icons.pie_chart_outline, Icons.pie_chart, 'Visão geral'),
                Expanded(
                  child: Center(
                    heightFactor: 1,
                    child: Material(
                      color: HColors.primary,
                      borderRadius: BorderRadius.circular(16),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () => showTransactionSheet(context),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.add, size: 20, color: HColors.onPrimary),
                              Text('Novo', style: HText.labelSm.copyWith(color: HColors.onPrimary)),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                tab(2, Icons.credit_card_outlined, Icons.credit_card, 'Cartões'),
                tab(3, Icons.person_outline, Icons.person, 'Perfil'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
