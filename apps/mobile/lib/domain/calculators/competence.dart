const _long = [
  'Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', //
  'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro',
];

String _pad(int n) => '$n'.padLeft(2, '0');
(int, int) _split(String c) => (int.parse(c.substring(0, 4)), int.parse(c.substring(5, 7)));

String addMonths(String competence, int n) {
  final (y, m) = _split(competence);
  final total = y * 12 + (m - 1) + n;
  return '${total ~/ 12}-${_pad(total % 12 + 1)}';
}

/// Vencimento no mês; dia 31 cai no último dia dos meses curtos.
String dueDate(String competence, int day) {
  final (y, m) = _split(competence);
  final last = DateTime.utc(y, m + 1, 0).day;
  return '$competence-${_pad(day < last ? day : last)}';
}

String currentCompetence([DateTime? now]) {
  final d = now ?? DateTime.now();
  return '${d.year}-${_pad(d.month)}';
}

String monthLong(String c) => '${_long[_split(c).$2 - 1]} ${_split(c).$1}';
String monthShort(String c) => _long[_split(c).$2 - 1].substring(0, 3);
String monthShortYear(String c) => '${monthShort(c)}/${c.substring(2, 4)}';
String dayMonth(String date) => '${date.substring(8, 10)}/${date.substring(5, 7)}';
