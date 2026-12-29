import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../domain/calculators/competence.dart';
import '../../domain/calculators/money.dart';
import '../../domain/calculators/summary.dart';
import '../../domain/models/models.dart';

class OverviewPage extends ConsumerWidget {
  const OverviewPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    String categoryName(String? id) => categories.where((c) => c.id == id).firstOrNull?.name ?? 'Sem categoria';
    final muted = HText.bodySm.copyWith(color: HColors.muted);

    return HPage(
      builder: (txs, accounts, competence) {
        final future = projection(txs, competence, 6);
        final last = future.last;
        final loanIds = {for (final a in accounts) if (a.kind == AccountKind.loan) a.id};
        final loans = [
          for (final t in txs)
            if (t.competence == competence && loanIds.contains(t.accountId) && t.installmentTotal != null) t,
        ];
        return [
          _MonthsCard(monthlySeries(txs, addMonths(competence, -5), 6), key: ValueKey(competence)),
          const SizedBox(height: 24),
          HCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Projeção de saldo', style: HText.headline),
                Text('Soma dos próximos 6 meses já lançados, sem o saldo atual', style: muted),
                const SizedBox(height: 12),
                Money(last.balanceCents, size: 28, color: last.balanceCents < 0 ? HColors.remainingText : HColors.primaryText),
                Text('em ${monthShortYear(last.competence)}', style: muted),
                const SizedBox(height: 12),
                Semantics(
                  label: [for (final p in future) '${monthShortYear(p.competence)}: ${formatBRL(p.balanceCents)}'].join(', '),
                  child: SizedBox(
                    height: 96,
                    width: double.infinity,
                    child: CustomPaint(painter: _LinePainter([for (final p in future) p.balanceCents])),
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    for (final (i, p) in future.indexed)
                      Expanded(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment(i * 2 / (future.length - 1) - 1, 0),
                          child: Text(monthShort(p.competence), style: muted),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          HCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Despesas por categoria', style: HText.headline),
                for (final c in categoryTotals(txs, competence)) ...[
                  const SizedBox(height: 14),
                  Wrap(
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(categoryName(c.categoryId), style: HText.titleSm),
                      Text('${formatBRL(c.totalCents)} · ${c.percent}%', style: muted),
                    ],
                  ),
                  const SizedBox(height: 4),
                  HProgress(c.percent, label: categoryName(c.categoryId)),
                ],
              ],
            ),
          ),
          if (loans.isNotEmpty) ...[
            const SizedBox(height: 24),
            Text('Empréstimos em andamento', style: HText.headline),
            for (final t in loans)
              Padding(
                padding: const EdgeInsets.only(top: 12),
                child: HCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(child: Text(t.description, style: HText.title)),
                          RowMoney(t.amountCents),
                        ],
                      ),
                      const SizedBox(height: 12),
                      HProgress((t.installmentNumber! * 100 / t.installmentTotal!).round(), label: t.description),
                      const SizedBox(height: 8),
                      Text(
                        'Parcela ${t.installmentNumber} de ${t.installmentTotal} · restam ${t.installmentTotal! - t.installmentNumber!} depois desta',
                        style: muted,
                      ),
                    ],
                  ),
                ),
              ),
          ],
        ];
      },
    );
  }
}

class _MonthsCard extends StatefulWidget {
  const _MonthsCard(this.data, {super.key});

  final List<MonthPoint> data;

  @override
  State<_MonthsCard> createState() => _MonthsCardState();
}

class _MonthsCardState extends State<_MonthsCard> {
  int _selected = 5;

  @override
  Widget build(BuildContext context) {
    final top = widget.data.fold(1, (m, p) => math.max(m, math.max(p.incomeCents, p.expenseCents)));
    final month = widget.data[_selected];
    Widget bar(int cents, Color color) => Container(
      width: 10,
      height: 96 * math.max(0, cents) / top,
      decoration: BoxDecoration(color: color, borderRadius: const BorderRadius.vertical(top: Radius.circular(4))),
    );
    return HCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Entradas e despesas', style: HText.headline),
          Text('Últimos 6 meses. Toque em um mês para ver os valores.', style: HText.bodySm.copyWith(color: HColors.muted)),
          const SizedBox(height: 16),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              for (final (i, p) in widget.data.indexed)
                Expanded(
                  child: Semantics(
                    button: true,
                    selected: i == _selected,
                    label: monthLong(p.competence),
                    excludeSemantics: true,
                    onTap: () => setState(() => _selected = i),
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => setState(() => _selected = i),
                      child: Opacity(
                        opacity: i == _selected ? 1 : 0.6,
                        child: Column(
                          children: [
                            SizedBox(
                              height: 96,
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.end,
                                spacing: 4,
                                children: [bar(p.incomeCents, HColors.primary), bar(p.expenseCents, HColors.ink)],
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(monthShort(p.competence), style: HText.labelSm),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const Divider(height: 24, color: HColors.outlineVariant),
          Text(monthShortYear(month.competence), style: HText.titleSm),
          Text('Entradas: ${formatBRL(month.incomeCents)}', style: HText.bodySm.copyWith(color: HColors.primaryText)),
          Text('Despesas: ${formatBRL(month.expenseCents)}', style: HText.bodySm),
        ],
      ),
    );
  }
}

class _LinePainter extends CustomPainter {
  const _LinePainter(this.values);

  final List<int> values;

  @override
  void paint(Canvas canvas, Size size) {
    // O zero sempre entra na escala, para um saldo negativo ficar evidente.
    final low = values.fold(0, math.min);
    final high = math.max(values.fold(0, math.max), low + 1);
    double y(int v) => 4 + (size.height - 8) * (high - v) / (high - low);
    final points = [
      for (final (i, v) in values.indexed) Offset(4 + (size.width - 8) * i / (values.length - 1), y(v)),
    ];
    canvas.drawLine(Offset(0, y(0)), Offset(size.width, y(0)), Paint()..color = HColors.outline);
    final line = Path()..addPolygon(points, false);
    final area = Path.from(line)
      ..lineTo(points.last.dx, y(0))
      ..lineTo(points.first.dx, y(0))
      ..close();
    canvas
      ..drawPath(area, Paint()..color = HColors.primary.withValues(alpha: 0.12))
      ..drawPath(
        line,
        Paint()
          ..color = HColors.primary
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    for (final p in points) {
      canvas.drawCircle(p, 4, Paint()..color = HColors.primary);
    }
  }

  @override
  bool shouldRepaint(_LinePainter old) => old.values != values;
}
