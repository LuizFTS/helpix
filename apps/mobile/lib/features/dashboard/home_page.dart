import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../domain/calculators/competence.dart';
import '../../domain/calculators/summary.dart';
import '../../domain/models/models.dart';

String formatVariation(int permille) =>
    '${permille > 0 ? '+' : ''}${(permille / 10).toStringAsFixed(1).replaceAll('.', ',')}%';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) => HPage(
    builder: (txs, accounts, competence) => [
      _SummaryCard(monthSummary(txs, competence)),
      const SizedBox(height: 24),
      Text('Por banco', style: HText.headline),
      const SizedBox(height: 12),
      ...accountCards(context, txs, accounts, competence),
    ],
  );
}

List<Widget> accountCards(BuildContext context, List<Tx> txs, List<Account> accounts, String competence) {
  final summaries = accountSummaries(txs, accounts, competence);
  if (summaries.isEmpty) {
    return const [EmptyCard(title: 'Nenhuma despesa neste mês', message: 'Toque em Novo para criar um lançamento.')];
  }
  return [
    for (final s in summaries)
      Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: AccountCard(
          account: accounts.firstWhere((a) => a.id == s.accountId),
          summary: s,
          competence: competence,
          onTap: () => context.go('/cartoes/${Uri.encodeComponent(s.accountId)}'),
        ),
      ),
  ];
}

class _SummaryCard extends StatelessWidget {
  const _SummaryCard(this.summary);

  final MonthSummary summary;

  @override
  Widget build(BuildContext context) {
    final variation = summary.incomeVariationPermille;
    final label = HText.labelSm.copyWith(color: HColors.muted);
    return HCard(
      onTap: () => context.go('/cartoes/$incomeRouteId'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text('Total de entradas', style: HText.body.copyWith(color: HColors.muted)),
              if (variation != null)
                Pill(
                  '${formatVariation(variation)} vs mês anterior',
                  background: HColors.primaryContainer,
                  foreground: HColors.onPrimaryContainer,
                ),
            ],
          ),
          const SizedBox(height: 8),
          FittedBox(fit: BoxFit.scaleDown, child: Money(summary.incomeCents, size: 42)),
          const Divider(height: 32, color: HColors.outlineVariant),
          Row(
            children: [
              for (final (text, cents, color) in [
                ('Despesas', summary.expenseCents, HColors.ink),
                ('Saldo', summary.balanceCents, summary.balanceCents < 0 ? HColors.remainingText : HColors.primaryText),
              ])
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(text, style: label),
                      const SizedBox(height: 4),
                      FittedBox(fit: BoxFit.scaleDown, child: Money(cents, size: 28, color: color)),
                    ],
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Identificador da lista de entradas na rota de detalhe.
const incomeRouteId = '_entradas';

class AccountCard extends StatelessWidget {
  const AccountCard({super.key, required this.account, required this.summary, required this.competence, this.onTap});

  final Account account;
  final AccountSummary summary;
  final String competence;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => HCard(
    onTap: onTap,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(account.name, style: HText.title),
                      Pill(account.kindLabel),
                    ],
                  ),
                  if (account.dueDay case final day?)
                    Text('Vence ${dayMonth(dueDate(competence, day))}', style: HText.bodySm.copyWith(color: HColors.muted)),
                ],
              ),
            ),
            const SizedBox(width: 8),
            RowMoney(summary.totalCents),
          ],
        ),
        const SizedBox(height: 12),
        HProgress(summary.percent, label: 'Pagamento de ${account.name}'),
        const SizedBox(height: 12),
        PaidRemaining(paid: summary.paidCents, remaining: summary.remainingCents),
      ],
    ),
  );
}
