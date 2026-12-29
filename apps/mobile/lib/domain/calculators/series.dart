import '../models/models.dart';
import 'competence.dart';

const recurrenceHorizon = 24;

/// Divide o total em parcelas que somam exatamente o total.
List<int> splitInstallments(int totalCents, int count) {
  final abs = totalCents.abs();
  final base = abs ~/ count;
  final extra = abs % count;
  return [for (var i = 0; i < count; i++) totalCents.sign * (base + (i < extra ? 1 : 0))];
}

List<String> recurrenceMonths(String start, String? end) => [
  for (var i = 0; i < recurrenceHorizon; i++)
    if (end == null || addMonths(start, i).compareTo(end) <= 0) addMonths(start, i),
];

bool inSeries(Tx t) => t.recurrenceId != null || t.planId != null || (t.installmentTotal ?? 0) > 1;

/// As parcelas da planilha não têm vínculo entre si, e a descrição pode terminar em "- 3/6".
String _seriesName(Tx t) =>
    t.description.replaceFirst(RegExp(r'\s*-?\s*\d+/\d+\s*$'), '').replaceAll(RegExp(r'\s+'), ' ').trim().toLowerCase();

/// O lançamento e os demais da série no mesmo mês ou depois. Meses anteriores nunca entram.
List<Tx> followingInSeries(Tx tx, Iterable<Tx> transactions) {
  bool same(Tx t) {
    if (t.id == tx.id) return true;
    if (t.competence.compareTo(tx.competence) < 0 || !inSeries(tx)) return false;
    if (tx.recurrenceId != null) return t.recurrenceId == tx.recurrenceId;
    if (tx.planId != null) return t.planId == tx.planId;
    return t.planId == null &&
        t.recurrenceId == null &&
        t.type == tx.type &&
        t.accountId == tx.accountId &&
        t.installmentTotal == tx.installmentTotal &&
        _seriesName(t) == _seriesName(tx);
  }

  return transactions.where(same).toList();
}
