import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../data/repositories/repository.dart';
import '../../domain/calculators/competence.dart';
import '../../domain/calculators/entries.dart';
import '../../domain/calculators/money.dart';
import '../../domain/calculators/series.dart';
import '../../domain/models/models.dart';

/// Cria um lançamento ou edita [tx].
Future<void> showTransactionSheet(BuildContext context, {Tx? tx}) => showModalBottomSheet(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  useRootNavigator: true,
  showDragHandle: true,
  backgroundColor: HColors.surface,
  builder: (_) => TransactionSheet(tx: tx),
);

/// Digitação de valor a partir dos centavos: 1 → 0,01 → 0,12 → 1,23.
class CentsFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(TextEditingValue old, TextEditingValue value) {
    final digits = value.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length > 11) return old;
    final cents = int.tryParse(digits) ?? 0;
    final text = amountText(value.text.contains('-') ? -cents : cents);
    return TextEditingValue(
      text: text,
      selection: TextSelection.collapsed(offset: text.length),
    );
  }
}

String amountText(int cents) => formatBRL(cents).replaceFirst('R\$ ', '');

class TransactionSheet extends ConsumerStatefulWidget {
  const TransactionSheet({super.key, this.tx});

  final Tx? tx;

  @override
  ConsumerState<TransactionSheet> createState() => _TransactionSheetState();
}

class _TransactionSheetState extends ConsumerState<TransactionSheet> {
  late final Tx? _tx = widget.tx;
  late final _amount = TextEditingController(text: amountText(_tx?.amountCents ?? 0));
  late final _description = TextEditingController(text: _tx?.description);
  late TxType _type = _tx?.type ?? TxType.expense;
  late String? _accountId = _tx?.accountId;
  late String? _categoryId = _tx?.categoryId;
  late String _competence = _tx?.competence ?? ref.read(competenceProvider);
  late bool _paid = _tx?.isPaid ?? false;
  Frequency _frequency = Frequency.once;
  int _installments = 3;
  Scope _scope = Scope.one;
  String? _error;
  bool _busy = false;

  bool get _inSeries => _tx?.planId != null || _tx?.recurrenceId != null;

  @override
  void dispose() {
    _amount.dispose();
    _description.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final cents = parseBRL(_amount.text);
    final description = _description.text.trim();
    final accountId = _type == TxType.income ? null : _accountId;
    final problem = cents == null
        ? 'Informe o valor.'
        : description.isEmpty
        ? 'Informe a descrição.'
        : _type == TxType.expense && accountId == null
        ? 'Escolha uma conta. Você pode criar contas em Perfil.'
        : null;
    if (problem != null) return setState(() => _error = problem);

    final repo = ref.read(repositoryProvider);
    final now = DateTime.now();
    final tx = _tx;
    if (tx == null) {
      repo.create(
        buildEntries(
          EntryDraft(
            description: description,
            amountCents: cents!,
            type: _type,
            competence: _competence,
            date: dueDate(currentCompetence(now), now.day),
            accountId: accountId,
            categoryId: _categoryId,
            paid: _paid,
            frequency: _frequency,
            installments: _installments,
          ),
          repo.newId(),
          now.toUtc().toIso8601String(),
        ),
      );
      return Navigator.pop(context);
    }
    // Só o que mudou, para não desfazer uma edição feita no desktop ao mesmo tempo.
    await _run(
      () => repo.update(tx, {
        if (description != tx.description) 'description': description,
        if (cents != tx.amountCents) 'amountCents': cents,
        if (accountId != tx.accountId) 'accountId': accountId,
        if (_categoryId != tx.categoryId) 'categoryId': _categoryId,
        if (_competence != tx.competence) 'competence': _competence,
        if (_paid != tx.isPaid) ...{
          'status': _paid ? TxStatus.paid.name : TxStatus.pending.name,
          'paidAt': _paid ? now.toUtc().toIso8601String() : null,
        },
      }, _scope),
    );
  }

  Future<void> _delete() async {
    final tx = _tx!;
    final repo = ref.read(repositoryProvider);
    var following = const <Tx>[];
    String? warning;
    setState(() => _busy = true);
    try {
      following = await repo.findFollowing(tx);
    } catch (e) {
      warning = '$e';
    }
    if (!mounted) return;
    setState(() => _busy = false);

    final months = [for (final t in following) t.competence]..sort();
    final total = following.fold(0, (sum, t) => sum + t.amountCents);
    final noun = tx.installmentTotal != null ? 'parcela' : 'lançamento';
    final chosen = await showDialog<List<Tx>>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Excluir lançamento?'),
        content: Text(
          following.isEmpty
              ? ['"${tx.description}" será excluído.', ?warning].join('\n\n')
              : '"${tx.description}" tem mais ${following.length} $noun${following.length == 1 ? '' : 's'}, '
                    'até ${monthShortYear(months.last)}, somando ${formatBRL(total)}. Excluir também?\n\n'
                    'Os meses anteriores nunca são excluídos.',
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
          TextButton(
            onPressed: () => Navigator.pop(context, const <Tx>[]),
            child: Text(following.isEmpty ? 'Excluir' : 'Só este'),
          ),
          if (following.isNotEmpty)
            TextButton(
              onPressed: () => Navigator.pop(context, following),
              child: Text('Este mês e os próximos (${following.length + 1})'),
            ),
        ],
      ),
    );
    if (chosen == null) return;
    repo.delete(tx, following: chosen);
    if (mounted) Navigator.pop(context);
  }

  Future<void> _run(Future<void> Function() action) async {
    setState(() => _busy = true);
    try {
      await action();
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (mounted) {
        setState(() {
          _error = '$e';
          _busy = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final editing = _tx != null;
    final label = HText.labelSm.copyWith(color: HColors.muted);
    const gap = SizedBox(height: 16);

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(20, 0, 20, 20 + MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(editing ? 'Editar lançamento' : 'Novo lançamento', style: HText.headline),
          gap,
          if (!editing) ...[
            Segmented(
              value: _type,
              options: const [(TxType.expense, 'Despesa'), (TxType.income, 'Entrada')],
              onChanged: (v) => setState(() => _type = v),
            ),
            gap,
          ],
          Text(
            _frequency == Frequency.installments ? 'Valor total' : 'Valor',
            style: label,
            textAlign: TextAlign.center,
          ),
          TextField(
            key: const Key('amount'),
            controller: _amount,
            autofocus: !editing,
            textAlign: TextAlign.center,
            keyboardType: const TextInputType.numberWithOptions(signed: true),
            inputFormatters: [CentsFormatter()],
            style: HText.display(42),
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
              filled: false,
              border: InputBorder.none,
              enabledBorder: InputBorder.none,
              focusedBorder: InputBorder.none,
            ),
          ),
          TextField(
            key: const Key('description'),
            controller: _description,
            maxLength: 200,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(labelText: 'Descrição', counterText: ''),
          ),
          if (_type == TxType.expense) ...[
            gap,
            Text('Conta ou banco', style: label),
            Wrap(
              spacing: 6,
              children: [
                for (final a in accounts)
                  HChip(a.name, selected: a.id == _accountId, onTap: () => setState(() => _accountId = a.id)),
              ],
            ),
          ],
          gap,
          DropdownButtonFormField<String?>(
            initialValue: categories.any((c) => c.id == _categoryId) ? _categoryId : null,
            isExpanded: true,
            decoration: const InputDecoration(labelText: 'Categoria'),
            style: HText.body,
            items: [
              const DropdownMenuItem(child: Text('Sem categoria')),
              for (final c in categories) DropdownMenuItem(value: c.id, child: Text(c.name)),
            ],
            onChanged: (v) => setState(() => _categoryId = v),
          ),
          gap,
          FittedBox(
            fit: BoxFit.scaleDown,
            child: MonthStepper(
              competence: _competence,
              color: HColors.background,
              onMove: (n) => setState(() => _competence = addMonths(_competence, n)),
            ),
          ),
          gap,
          if (!editing)
            Segmented(
              value: _frequency,
              options: const [
                (Frequency.once, 'Único'),
                (Frequency.fixed, 'Fixo'),
                (Frequency.installments, 'Parcelado'),
              ],
              onChanged: (v) => setState(() => _frequency = v),
            ),
          if (_frequency == Frequency.fixed)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Cria os próximos $recurrenceHorizon meses.', style: label),
            ),
          if (_frequency == Frequency.installments)
            Row(
              children: [
                IconButton(
                  tooltip: 'Diminuir parcelas',
                  onPressed: _installments > 2 ? () => setState(() => _installments--) : null,
                  icon: const Icon(Icons.remove),
                ),
                Text('${_installments}x', style: HText.title),
                IconButton(
                  tooltip: 'Aumentar parcelas',
                  onPressed: _installments < 120 ? () => setState(() => _installments++) : null,
                  icon: const Icon(Icons.add),
                ),
                Expanded(
                  child: Text(
                    'de ${formatBRL(splitInstallments(parseBRL(_amount.text) ?? 0, _installments).first)}',
                    textAlign: TextAlign.end,
                    style: HText.titleSm.copyWith(color: HColors.primaryText),
                  ),
                ),
              ],
            ),
          if (_inSeries)
            Segmented(
              value: _scope,
              options: const [(Scope.one, 'Só este'), (Scope.following, 'Este e os próximos')],
              onChanged: (v) => setState(() => _scope = v),
            ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(_frequency == Frequency.once ? 'Já está pago' : 'O primeiro já está pago', style: HText.titleSm),
            value: _paid,
            onChanged: (v) => setState(() => _paid = v),
          ),
          if (_error case final error?)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(error, style: HText.body.copyWith(color: HColors.remainingText)),
            ),
          FilledButton(onPressed: _busy ? null : _save, child: const Text('Salvar')),
          if (editing)
            TextButton(
              onPressed: _busy ? null : _delete,
              child: Text('Excluir', style: HText.label.copyWith(color: HColors.remainingText)),
            ),
        ],
      ),
    );
  }
}
