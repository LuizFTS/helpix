import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:helpix/domain/calculators/competence.dart';
import 'package:helpix/domain/calculators/entries.dart';
import 'package:helpix/domain/calculators/money.dart';
import 'package:helpix/domain/calculators/series.dart';
import 'package:helpix/domain/calculators/summary.dart';
import 'package:helpix/domain/models/models.dart';

typedef Json = Map<String, dynamic>;

List<Tx> _txs(Json i) => [for (final Json t in i['transactions']) Tx.fromMap(t['id'], t)];
List<Account> _accounts(Json i) => [for (final Json a in i['accounts']) Account.fromMap(a['id'], a)];

final Map<String, Object? Function(Json)> _run = {
  'formatBRL': (i) => formatBRL(i['cents']),
  'parseBRL': (i) => parseBRL(i['text']),
  'addMonths': (i) => addMonths(i['competence'], i['n']),
  'dueDate': (i) => dueDate(i['competence'], i['day']),
  'splitInstallments': (i) => splitInstallments(i['totalCents'], i['count']),
  'recurrenceMonths': (i) => recurrenceMonths(i['start'], i['end']),
  'followingInSeries': (i) => [
    for (final t in followingInSeries(Tx.fromMap(i['tx']['id'], i['tx']), _txs(i))) t.id,
  ],
  'monthSummary': (i) {
    final s = monthSummary(_txs(i), i['competence']);
    return {
      'incomeCents': s.incomeCents,
      'expenseCents': s.expenseCents,
      'balanceCents': s.balanceCents,
      'paidCents': s.paidCents,
      'remainingCents': s.remainingCents,
      'incomeVariationPermille': s.incomeVariationPermille,
    };
  },
  'accountSummaries': (i) => [
    for (final s in accountSummaries(_txs(i), _accounts(i), i['competence']))
      {
        'accountId': s.accountId,
        'totalCents': s.totalCents,
        'paidCents': s.paidCents,
        'remainingCents': s.remainingCents,
        'percent': s.percent,
      },
  ],
  'categoryTotals': (i) => [
    for (final c in categoryTotals(_txs(i), i['competence']))
      {'categoryId': c.categoryId, 'totalCents': c.totalCents, 'percent': c.percent},
  ],
  'monthlySeries': (i) => [
    for (final m in monthlySeries(_txs(i), i['from'], i['count']))
      {'competence': m.competence, 'incomeCents': m.incomeCents, 'expenseCents': m.expenseCents},
  ],
  'buildEntries': (i) {
    final Json d = i['draft'];
    final r = buildEntries(
      EntryDraft(
        description: d['description'],
        amountCents: d['amountCents'],
        type: TxType.values.byName(d['type']),
        competence: d['competence'],
        date: d['date'],
        accountId: d['accountId'],
        categoryId: d['categoryId'],
        paid: d['paid'],
        frequency: Frequency.values.byName(d['frequency']),
        installments: d['installments'],
      ),
      i['id'],
      i['now'],
    );
    return {
      'transactions': [for (final t in r.transactions) {'id': t.id, ...t.toMap()}..remove('legacyKind')],
      'plan': r.plan == null ? null : {'id': r.id, ...r.plan!},
      'recurrence': r.recurrence == null ? null : {'id': r.id, ...r.recurrence!},
    };
  },
  'projection': (i) => [
    for (final p in projection(_txs(i), i['competence'], i['months']))
      {'competence': p.competence, 'balanceCents': p.balanceCents},
  ],
};

void main() {
  final files = Directory('../../contracts/test-cases').listSync().whereType<File>().where((f) => f.path.endsWith('.json'));
  test('encontra os contratos', () => expect(files, isNotEmpty));
  for (final f in files) {
    group(f.uri.pathSegments.last, () {
      for (final Json c in jsonDecode(f.readAsStringSync())) {
        test('${c['fn']}: ${c['name']}', () => expect(_run[c['fn']]!(c['input']), c['expected']));
      }
    });
  }
}
