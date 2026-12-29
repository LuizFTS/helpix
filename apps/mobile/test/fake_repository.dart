import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:helpix/data/repositories/repository.dart';
import 'package:helpix/domain/calculators/entries.dart';
import 'package:helpix/domain/calculators/series.dart';
import 'package:helpix/domain/models/models.dart';

/// Repositório em memória com os dados de contracts/test-cases/summary.json.
class FakeRepository implements Repository {
  FakeRepository() {
    final cases = jsonDecode(File('../../contracts/test-cases/summary.json').readAsStringSync()) as List;
    final input = cases.firstWhere((c) => c['fn'] == 'accountSummaries')['input'];
    for (final t in input['transactions']) {
      txs[t['id']] = Tx.fromMap(t['id'], t);
    }
    accounts = [for (final a in input['accounts']) Account.fromMap(a['id'], a)];
  }

  final Map<String, Tx> txs = {};
  late final List<Account> accounts;
  final _changes = StreamController<void>.broadcast();
  final List<(Map<String, dynamic>, Scope)> updates = [];
  bool offline = false;

  TxSnapshot get _snapshot => (items: txs.values.toList(), fromCache: offline);

  @override
  Stream<TxSnapshot> watchTransactions(String competence) async* {
    yield _snapshot;
    yield* _changes.stream.map((_) => _snapshot);
  }

  @override
  Stream<List<Account>> watchAccounts() => Stream.value(accounts);

  @override
  Stream<List<Category>> watchCategories() =>
      Stream.value(const [Category(id: 'mercado', name: 'Mercado'), Category(id: 'lazer', name: 'Lazer')]);

  @override
  String newId() => 'novo';

  @override
  void create(EntryResult entry) {
    for (final t in entry.transactions) {
      txs[t.id] = t;
    }
    _changes.add(null);
  }

  void _patch(String id, Map<String, dynamic> patch) => txs[id] = Tx.fromMap(id, {...txs[id]!.toMap(), ...patch});

  @override
  void setPaid(Iterable<String> ids, {required bool paid}) {
    for (final id in ids.toList()) {
      _patch(id, {'status': paid ? 'paid' : 'pending'});
    }
    _changes.add(null);
  }

  @override
  Future<void> update(Tx tx, Map<String, dynamic> patch, Scope scope) async {
    if (scope == Scope.following && offline) throw const RepositoryException('Conecte-se à internet');
    updates.add((patch, scope));
    _patch(tx.id, patch);
    _changes.add(null);
  }

  @override
  Future<List<Tx>> findFollowing(Tx tx) async {
    if (offline) throw const RepositoryException('Sem conexão');
    return followingInSeries(tx, txs.values)..removeWhere((t) => t.id == tx.id);
  }

  @override
  void delete(Tx tx, {List<Tx> following = const []}) {
    for (final t in [tx, ...following]) {
      txs.remove(t.id);
    }
    _changes.add(null);
  }

  @override
  void saveAccount(Account account) => accounts.add(account);

  @override
  void saveCategory(Category category) {}
}
