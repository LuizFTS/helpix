import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/calculators/competence.dart';
import '../../domain/calculators/summary.dart';
import '../../domain/models/models.dart';
import '../dashboard/home_page.dart';
import '../transactions/transaction_sheet.dart';

class CardsPage extends StatelessWidget {
  const CardsPage({super.key});

  @override
  Widget build(BuildContext context) => HPage(
    builder: (txs, accounts, competence) => [
      Text('Cartões e contas', style: HText.headline),
      const SizedBox(height: 12),
      ...accountCards(context, txs, accounts, competence),
    ],
  );
}

enum _Filter {
  all('Todos'),
  open('Pendentes'),
  paid('Pagos'),
  installments('Parcelados');

  const _Filter(this.label);
  final String label;

  bool matches(Tx t) => switch (this) {
    all => true,
    open => !t.isPaid,
    paid => t.isPaid,
    installments => t.installmentTotal != null,
  };
}

/// Lançamentos de uma conta, ou as entradas do mês quando [accountId] é [incomeRouteId].
class AccountDetailPage extends ConsumerStatefulWidget {
  const AccountDetailPage({super.key, required this.accountId});

  final String accountId;

  @override
  ConsumerState<AccountDetailPage> createState() => _AccountDetailPageState();
}

class _AccountDetailPageState extends ConsumerState<AccountDetailPage> {
  _Filter _filter = _Filter.all;
  String _search = '';

  @override
  Widget build(BuildContext context) {
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final repo = ref.watch(repositoryProvider);
    final isIncome = widget.accountId == incomeRouteId;

    return HPage(
      leading: IconButton.filled(
        tooltip: 'Voltar',
        style: IconButton.styleFrom(backgroundColor: HColors.surface, foregroundColor: HColors.ink),
        onPressed: () => context.go('/cartoes'),
        icon: const Icon(Icons.arrow_back),
      ),
      builder: (txs, accounts, competence) {
        final account = accounts.where((a) => a.id == widget.accountId).firstOrNull;
        final summary = accountSummaries(
          txs,
          accounts,
          competence,
        ).where((s) => s.accountId == widget.accountId).firstOrNull;
        String categoryName(Tx t) => categories.where((c) => c.id == t.categoryId).firstOrNull?.name ?? 'Sem categoria';
        final items = [
          for (final t in txs)
            if (t.competence == competence &&
                (isIncome ? t.type == TxType.income : t.type == TxType.expense && t.accountId == widget.accountId))
              t,
        ]..sort((a, b) => a.description.toLowerCase().compareTo(b.description.toLowerCase()));
        final visible = [
          for (final t in items)
            if (_filter.matches(t) && '${t.description} ${categoryName(t)}'.toLowerCase().contains(_search)) t,
        ];
        final open = [for (final t in items) if (!t.isPaid) t.id];

        return [
          Text(isIncome ? 'Entradas' : account?.name ?? 'Conta', style: HText.headline),
          if (account?.dueDay case final day?)
            Text(
              '${account!.kindLabel} · Vence ${dayMonth(dueDate(competence, day))}',
              style: HText.bodySm.copyWith(color: HColors.muted),
            ),
          const SizedBox(height: 12),
          if (isIncome)
            HCard(child: Money(monthSummary(txs, competence).incomeCents, size: 42))
          else if (summary != null)
            HCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Total do mês', style: HText.labelSm.copyWith(color: HColors.muted)),
                  Money(summary.totalCents, size: 42),
                  const SizedBox(height: 16),
                  HProgress(summary.percent, label: 'Pagamento'),
                  const SizedBox(height: 12),
                  PaidRemaining(paid: summary.paidCents, remaining: summary.remainingCents),
                  const SizedBox(height: 16),
                  FilledButton.icon(
                    onPressed: open.isEmpty ? null : () => repo.setPaid(open, paid: true),
                    icon: const Icon(Icons.check_circle_outline, size: 18),
                    label: Text(open.isEmpty ? 'Tudo pago' : 'Marcar tudo como pago (${open.length})'),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 16),
          TextField(
            onChanged: (v) => setState(() => _search = v.trim().toLowerCase()),
            decoration: const InputDecoration(
              hintText: 'Buscar lançamento ou categoria',
              prefixIcon: Icon(Icons.search, size: 20),
              fillColor: HColors.surface,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            children: [
              for (final f in _Filter.values)
                HChip(f.label, selected: f == _filter, onTap: () => setState(() => _filter = f)),
            ],
          ),
          const SizedBox(height: 12),
          if (visible.isEmpty)
            const EmptyCard(title: 'Nenhum lançamento encontrado', message: 'Ajuste a busca, os filtros ou o mês.'),
          for (final t in visible)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _TxTile(
                tx: t,
                category: categoryName(t),
                onToggle: () => repo.setPaid([t.id], paid: !t.isPaid),
                onTap: () => showTransactionSheet(context, tx: t),
              ),
            ),
        ];
      },
    );
  }
}

class _TxTile extends StatelessWidget {
  const _TxTile({required this.tx, required this.category, required this.onToggle, required this.onTap});

  final Tx tx;
  final String category;
  final VoidCallback onToggle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final status = switch (tx.status) {
      TxStatus.paid => 'Pago',
      TxStatus.pending => 'Pendente',
      TxStatus.planned => 'Previsto',
    };
    return HCard(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(4, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            tooltip: tx.isPaid ? 'Marcar ${tx.description} como não pago' : 'Marcar ${tx.description} como pago',
            onPressed: onToggle,
            icon: Icon(
              tx.isPaid ? Icons.check_circle : Icons.radio_button_unchecked,
              color: tx.isPaid ? HColors.primary : HColors.outline,
            ),
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(tx.description, style: HText.titleSm),
                Text(
                  [
                    category,
                    if (tx.installmentTotal != null) '${tx.installmentNumber}/${tx.installmentTotal}',
                    status,
                  ].join(' · '),
                  style: HText.bodySm.copyWith(color: HColors.muted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          RowMoney(tx.amountCents, color: tx.isPaid || tx.type == TxType.income ? HColors.ink : HColors.remainingText),
        ],
      ),
    );
  }
}
