enum TxType { income, expense }

enum TxStatus { planned, pending, paid }

enum AccountKind { card, bank, pix, loan }

class Tx {
  const Tx({
    required this.id,
    required this.description,
    required this.amountCents,
    required this.type,
    required this.competence,
    this.date,
    this.accountId,
    this.categoryId,
    this.status = TxStatus.pending,
    this.paidAt,
    this.planId,
    this.installmentNumber,
    this.installmentTotal,
    this.recurrenceId,
    this.source = 'app',
    this.legacyKind,
  });

  factory Tx.fromMap(String id, Map<String, dynamic> m) => Tx(
    id: id,
    description: m['description'] as String,
    amountCents: m['amountCents'] as int,
    type: TxType.values.byName(m['type'] as String),
    competence: m['competence'] as String,
    date: m['date'] as String?,
    accountId: m['accountId'] as String?,
    categoryId: m['categoryId'] as String?,
    status: TxStatus.values.byName(m['status'] as String),
    paidAt: m['paidAt'] as String?,
    planId: m['planId'] as String?,
    installmentNumber: m['installmentNumber'] as int?,
    installmentTotal: m['installmentTotal'] as int?,
    recurrenceId: m['recurrenceId'] as String?,
    source: m['source'] as String? ?? 'app',
    legacyKind: m['legacyKind'] as String?,
  );

  final String id;
  final String description;
  final int amountCents;
  final TxType type;

  /// Mês em que o lançamento aparece, `AAAA-MM`.
  final String competence;
  final String? date;
  final String? accountId;
  final String? categoryId;
  final TxStatus status;
  final String? paidAt;
  final String? planId;
  final int? installmentNumber;
  final int? installmentTotal;
  final String? recurrenceId;
  final String source;
  final String? legacyKind;

  bool get isPaid => status == TxStatus.paid;

  Map<String, dynamic> toMap() => {
    'description': description,
    'amountCents': amountCents,
    'type': type.name,
    'competence': competence,
    'date': date,
    'accountId': accountId,
    'categoryId': categoryId,
    'status': status.name,
    'paidAt': paidAt,
    'planId': planId,
    'installmentNumber': installmentNumber,
    'installmentTotal': installmentTotal,
    'recurrenceId': recurrenceId,
    'source': source,
    'legacyKind': legacyKind,
  };
}

class Account {
  const Account({required this.id, required this.name, required this.kind, this.color, this.dueDay});

  factory Account.fromMap(String id, Map<String, dynamic> m) => Account(
    id: id,
    name: m['name'] as String,
    kind: AccountKind.values.byName(m['kind'] as String),
    color: m['color'] as String?,
    dueDay: m['dueDay'] as int?,
  );

  final String id;
  final String name;
  final AccountKind kind;
  final String? color;
  final int? dueDay;

  String get kindLabel => switch (kind) {
    AccountKind.card => 'Cartão',
    AccountKind.bank => 'Conta',
    AccountKind.pix => 'Pix',
    AccountKind.loan => 'Empréstimo',
  };

  Map<String, dynamic> toMap() => {'name': name, 'kind': kind.name, 'color': color, 'dueDay': dueDay};
}

class Category {
  const Category({required this.id, required this.name, this.icon, this.color});

  factory Category.fromMap(String id, Map<String, dynamic> m) =>
      Category(id: id, name: m['name'] as String, icon: m['icon'] as String?, color: m['color'] as String?);

  final String id;
  final String name;
  final String? icon;
  final String? color;

  Map<String, dynamic> toMap() => {'name': name, 'icon': icon, 'color': color};
}
