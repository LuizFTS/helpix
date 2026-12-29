String formatBRL(int cents) {
  final abs = cents.abs();
  final whole = '${abs ~/ 100}'.replaceAllMapped(RegExp(r'\B(?=(\d{3})+$)'), (_) => '.');
  return '${cents < 0 ? '-' : ''}R\$ $whole,${'${abs % 100}'.padLeft(2, '0')}';
}

final _brl = RegExp(r'^(-?)(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?$');

/// Converte texto no padrão brasileiro em centavos. Formato ambíguo devolve `null`.
int? parseBRL(String text) {
  final m = _brl.firstMatch(text.replaceAll(RegExp(r'R\$|\s'), ''));
  if (m == null) return null;
  final cents = int.parse(m[2]!.replaceAll('.', '')) * 100 + int.parse((m[3] ?? '').padRight(2, '0'));
  return m[1]!.isEmpty ? cents : -cents;
}
