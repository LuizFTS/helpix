import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:helpix/data/providers.dart';
import 'package:helpix/data/repositories/repository.dart';
import 'package:helpix/domain/models/models.dart';
import 'package:helpix/main.dart';
import 'package:material_ui/material_ui.dart';

import 'fake_repository.dart';

class _December extends CompetenceNotifier {
  @override
  String build() => '2026-12';
}

Future<FakeRepository> pumpApp(WidgetTester tester, {Size size = const Size(390, 844), double textScale = 1}) async {
  final repo = FakeRepository();
  tester.view.physicalSize = size * 2;
  tester.view.devicePixelRatio = 2;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearAllTestValues);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        userProvider.overrideWith((_) => Stream.value((uid: 'dev', name: 'Dev Helpix', email: 'dev@helpix.test'))),
        repositoryProvider.overrideWithValue(repo),
        competenceProvider.overrideWith(_December.new),
      ],
      child: const HelpixApp(),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

Future<void> openAccount(WidgetTester tester, String name) async {
  await tester.scrollUntilVisible(find.text(name), 200, scrollable: find.byType(Scrollable).first);
  await tester.ensureVisible(find.text(name));
  await tester.pumpAndSettle();
  await tester.tap(find.text(name));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('Início mostra os totais do mês', (tester) async {
    await pumpApp(tester);
    expect(find.text('+90,2% vs mês anterior'), findsOneWidget);
    expect(find.bySemanticsLabel(RegExp(r'R\$ 9\.984,32')), findsWidgets);
    expect(find.text('Nubank'), findsOneWidget);
  });

  testWidgets('marca um item e depois a conta inteira como paga', (tester) async {
    final repo = await pumpApp(tester);
    await openAccount(tester, 'Itaú');
    expect(find.text('Restante: R\$ 918,34'), findsOneWidget);
    await tester.tap(find.text('Marcar tudo como pago (2)'));
    await tester.pumpAndSettle();
    expect(find.text('Restante: R\$ 0,00'), findsOneWidget);
    expect(repo.txs['it2']!.isPaid, isTrue);
    expect(repo.txs['mp2']!.isPaid, isFalse);
  });

  testWidgets('cria um lançamento parcelado', (tester) async {
    final repo = await pumpApp(tester);
    await tester.tap(find.text('Novo'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('amount')), '10000');
    await tester.enterText(find.byKey(const Key('description')), 'Loja');
    await tester.tap(find.text('Parcelado'));
    await tester.pumpAndSettle();
    expect(find.text('de R\$ 33,34'), findsOneWidget);

    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Escolha uma conta'), findsOneWidget);

    final chip = find.widgetWithText(ChoiceChip, 'Nubank');
    await tester.ensureVisible(chip);
    await tester.tap(chip);
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect([for (var i = 1; i <= 3; i++) repo.txs['novo-$i']!.amountCents], [3334, 3333, 3333]);
    expect(repo.txs['novo-3']!.competence, '2027-02');
    expect(repo.txs['novo-1']!.accountId, 'nu');
  });

  testWidgets('edita só o que mudou', (tester) async {
    final repo = await pumpApp(tester);
    await openAccount(tester, 'Santander');
    await tester.scrollUntilVisible(find.text('sa1'), 200, scrollable: find.byType(Scrollable).first);
    await tester.ensureVisible(find.text('sa1'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('sa1'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const Key('description')), 'Luz');
    await tester.ensureVisible(find.text('Salvar'));
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(repo.updates.single.$1, {'description': 'Luz'});
    expect(repo.updates.single.$2, Scope.one);
  });

  for (final (button, left) in [
    ('Só este', ['a-11', 'a-1', 'a-2']),
    ('Este mês e os próximos (3)', ['a-11']),
    ('Cancelar', ['a-11', 'a-0', 'a-1', 'a-2']),
  ]) {
    testWidgets('excluir parcela: $button', (tester) async {
      final repo = await pumpApp(tester);
      for (final (id, month, n) in [('a-11', '2026-11', 1), ('a-0', '2026-12', 2), ('a-1', '2027-01', 3), ('a-2', '2027-02', 4)]) {
        repo.txs[id] = Tx(
          id: id,
          description: 'AAA - $n/4',
          amountCents: 1000,
          type: TxType.expense,
          competence: month,
          accountId: repo.accounts.firstWhere((a) => a.name == 'Santander').id,
          installmentNumber: n,
          installmentTotal: 4,
          source: 'sheet',
        );
      }
      repo.setPaid(const [], paid: true); // notifica a tela
      await tester.pumpAndSettle();
      await openAccount(tester, 'Santander');
      await tester.ensureVisible(find.text('AAA - 2/4'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('AAA - 2/4'));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Excluir'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();
      expect(find.textContaining('mais 2 parcelas'), findsOneWidget);
      await tester.tap(find.text(button));
      await tester.pumpAndSettle();
      expect([for (final id in repo.txs.keys) if (id.startsWith('a-')) id], left);
    });
  }

  testWidgets('as abas cabem em tela estreita com fonte grande', (tester) async {
    await pumpApp(tester, size: const Size(340, 640), textScale: 1.4);
    for (final tab in ['Visão geral', 'Cartões', 'Perfil', 'Novo']) {
      await tester.tap(find.text(tab));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
      await tester.drag(find.byType(Scrollable).last, const Offset(0, -500));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
    }
  });
}
