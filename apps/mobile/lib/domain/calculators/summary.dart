import '../models/models.dart';
import 'competence.dart';

int _sum(Iterable<Tx> txs) => txs.fold(0, (acc, t) => acc + t.amountCents);
Iterable<Tx> _inMonth(Iterable<Tx> txs, String c, TxType type) => txs.where((t) => t.competence == c && t.type == type);
int _percentOf(int part, int total) => total <= 0 ? 0 : (part * 100 / total).round().clamp(0, 100);

typedef MonthSummary = ({
  int incomeCents,
  int expenseCents,
  int balanceCents,
  int paidCents,
  int remainingCents,

  /// Variação das entradas em milésimos (902 = +90,2%); `null` sem base de comparação.
  int? incomeVariationPermille,
});

MonthSummary monthSummary(Iterable<Tx> txs, String competence) {
  final income = _sum(_inMonth(txs, competence, TxType.income));
  final expenses = _inMonth(txs, competence, TxType.expense).toList();
  final expense = _sum(expenses);
  final paid = _sum(expenses.where((t) => t.isPaid));
  final previous = _sum(_inMonth(txs, addMonths(competence, -1), TxType.income));
  return (
    incomeCents: income,
    expenseCents: expense,
    balanceCents: income - expense,
    paidCents: paid,
    remainingCents: expense - paid,
    incomeVariationPermille: previous > 0 ? ((income - previous) * 1000 / previous).round() : null,
  );
}

typedef AccountSummary = ({String accountId, int totalCents, int paidCents, int remainingCents, int percent});

List<AccountSummary> accountSummaries(Iterable<Tx> txs, List<Account> accounts, String competence) {
  final expenses = _inMonth(txs, competence, TxType.expense).toList();
  final sorted = [...accounts]
    ..sort((a, b) {
      final byDay = (a.dueDay ?? 99).compareTo(b.dueDay ?? 99);
      return byDay != 0 ? byDay : a.name.compareTo(b.name);
    });
  return [
    for (final a in sorted)
      if (expenses.where((t) => t.accountId == a.id).toList() case final own when own.isNotEmpty)
        _accountSummary(a.id, own),
  ];
}

AccountSummary _accountSummary(String id, List<Tx> own) {
  final total = _sum(own);
  final paid = _sum(own.where((t) => t.isPaid));
  return (
    accountId: id,
    totalCents: total,
    paidCents: paid,
    remainingCents: total - paid,
    percent: _percentOf(paid, total),
  );
}

typedef CategoryTotal = ({String? categoryId, int totalCents, int percent});

List<CategoryTotal> categoryTotals(Iterable<Tx> txs, String competence) {
  final expenses = _inMonth(txs, competence, TxType.expense).toList();
  final total = _sum(expenses);
  final byCategory = <String?, int>{};
  for (final t in expenses) {
    byCategory[t.categoryId] = (byCategory[t.categoryId] ?? 0) + t.amountCents;
  }
  return [
    for (final e in byCategory.entries)
      (categoryId: e.key, totalCents: e.value, percent: _percentOf(e.value, total)),
  ]..sort((a, b) => b.totalCents.compareTo(a.totalCents));
}

typedef MonthPoint = ({String competence, int incomeCents, int expenseCents});

List<MonthPoint> monthlySeries(Iterable<Tx> txs, String from, int count) => [
  for (var i = 0; i < count; i++)
    (
      competence: addMonths(from, i),
      incomeCents: _sum(_inMonth(txs, addMonths(from, i), TxType.income)),
      expenseCents: _sum(_inMonth(txs, addMonths(from, i), TxType.expense)),
    ),
];

typedef BalancePoint = ({String competence, int balanceCents});

/// Saldo acumulado dos próximos meses, partindo de zero no mês seguinte.
List<BalancePoint> projection(Iterable<Tx> txs, String competence, int months) {
  var balance = 0;
  return [
    for (final m in monthlySeries(txs, addMonths(competence, 1), months))
      (competence: m.competence, balanceCents: balance += m.incomeCents - m.expenseCents),
  ];
}
