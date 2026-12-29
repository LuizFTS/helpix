import '../models/models.dart';
import 'competence.dart';
import 'series.dart';

enum Frequency { once, fixed, installments }

class EntryDraft {
  const EntryDraft({
    required this.description,
    required this.amountCents,
    required this.type,
    required this.competence,
    this.date,
    this.accountId,
    this.categoryId,
    this.paid = false,
    this.frequency = Frequency.once,
    this.installments = 1,
  });

  final String description;

  /// Valor total; em parcelados, a soma de todas as parcelas.
  final int amountCents;
  final TxType type;
  final String competence;
  final String? date;
  final String? accountId;
  final String? categoryId;
  final bool paid;
  final Frequency frequency;
  final int installments;
}

/// `plan` e `recurrence` já vêm no formato gravado, com o `id` à parte.
typedef EntryResult = ({
  String id,
  List<Tx> transactions,
  Map<String, dynamic>? plan,
  Map<String, dynamic>? recurrence,
});

/// Gera os lançamentos de uma vez. "Já está pago" vale só para o primeiro.
EntryResult buildEntries(EntryDraft draft, String id, String now) {
  Tx make(String txId, int index, String month, int cents, {int? number, int? total, String? planId, String? recurrenceId}) {
    final paid = draft.paid && index == 0;
    return Tx(
      id: txId,
      description: draft.description,
      amountCents: cents,
      type: draft.type,
      competence: month,
      date: index == 0 ? draft.date : null,
      accountId: draft.accountId,
      categoryId: draft.categoryId,
      status: paid ? TxStatus.paid : (cents == 0 ? TxStatus.planned : TxStatus.pending),
      paidAt: paid ? now : null,
      planId: planId,
      installmentNumber: number,
      installmentTotal: total,
      recurrenceId: recurrenceId,
    );
  }

  switch (draft.frequency) {
    case Frequency.once:
      return (id: id, transactions: [make(id, 0, draft.competence, draft.amountCents)], plan: null, recurrence: null);
    case Frequency.fixed:
      final months = recurrenceMonths(draft.competence, null);
      return (
        id: id,
        transactions: [
          for (final (i, m) in months.indexed) make('$id-$m', i, m, draft.amountCents, recurrenceId: id),
        ],
        plan: null,
        recurrence: {
          'description': draft.description,
          'amountCents': draft.amountCents,
          'accountId': draft.accountId,
          'startCompetence': draft.competence,
          'endCompetence': null,
        },
      );
    case Frequency.installments:
      final total = draft.installments;
      final amounts = splitInstallments(draft.amountCents, total);
      return (
        id: id,
        transactions: [
          for (final (i, cents) in amounts.indexed)
            make('$id-${i + 1}', i, addMonths(draft.competence, i), cents, number: i + 1, total: total, planId: id),
        ],
        plan: {
          'description': draft.description,
          'total': total,
          'firstCompetence': draft.competence,
          'installmentCents': amounts.last,
          'accountId': draft.accountId,
        },
        recurrence: null,
      );
  }
}
