import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../domain/calculators/competence.dart';
import '../../domain/calculators/entries.dart';
import '../../domain/calculators/series.dart';
import '../../domain/models/models.dart';

enum Scope { one, following }

typedef TxSnapshot = ({List<Tx> items, bool fromCache});

/// Mensagem pronta para mostrar na tela.
class RepositoryException implements Exception {
  const RepositoryException(this.message);
  final String message;
  @override
  String toString() => message;
}

abstract interface class Repository {
  Stream<TxSnapshot> watchTransactions(String competence);
  Stream<List<Account>> watchAccounts();
  Stream<List<Category>> watchCategories();
  String newId();
  void create(EntryResult entry);
  void setPaid(Iterable<String> ids, {required bool paid});
  Future<void> update(Tx tx, Map<String, dynamic> patch, Scope scope);

  /// Os demais da série, do mês de [tx] em diante. Exige conexão.
  Future<List<Tx>> findFollowing(Tx tx);

  /// Com [following], a recorrência de [tx] também se encerra no mês anterior.
  void delete(Tx tx, {List<Tx> following = const []});
  void saveAccount(Account account);
  void saveCategory(Category category);
}

class FirestoreRepository implements Repository {
  FirestoreRepository(this._db, this._uid, this._onError);

  final FirebaseFirestore _db;
  final String _uid;
  final void Function(Object) _onError;

  static const _monthsBack = 6;
  static const _monthsAhead = 6;
  static const _batchLimit = 400;

  CollectionReference<Map<String, dynamic>> _col(String name) => _db.collection('users').doc(_uid).collection(name);

  @override
  String newId() => _col('transactions').doc().id;

  /// Meses em volta do selecionado: o bastante para a série histórica e a projeção.
  @override
  Stream<TxSnapshot> watchTransactions(String competence) => _col('transactions')
      .where('competence', isGreaterThanOrEqualTo: addMonths(competence, -_monthsBack))
      .where('competence', isLessThanOrEqualTo: addMonths(competence, _monthsAhead))
      .snapshots(includeMetadataChanges: true)
      .map((s) => (items: [for (final d in s.docs) Tx.fromMap(d.id, d.data())], fromCache: s.metadata.isFromCache));

  @override
  Stream<List<Account>> watchAccounts() => _col('accounts').snapshots().map(
    (s) => [for (final d in s.docs) Account.fromMap(d.id, d.data())]..sort((a, b) => a.name.compareTo(b.name)),
  );

  @override
  Stream<List<Category>> watchCategories() => _col('categories').snapshots().map(
    (s) => [for (final d in s.docs) Category.fromMap(d.id, d.data())]..sort((a, b) => a.name.compareTo(b.name)),
  );

  /// Grava em lotes sem esperar o servidor: offline, o `commit` só completa quando
  /// a conexão volta, mas a tela já reflete a mudança local.
  void _write<T>(Iterable<T> items, void Function(WriteBatch batch, T item) apply) {
    final list = items.toList();
    for (var i = 0; i < list.length; i += _batchLimit) {
      final batch = _db.batch();
      for (final item in list.skip(i).take(_batchLimit)) {
        apply(batch, item);
      }
      unawaited(batch.commit().catchError(_onError));
    }
  }

  void _set(String collection, String id, Map<String, dynamic> data, {bool merge = false}) =>
      _write([data], (b, d) => b.set(_col(collection).doc(id), d, SetOptions(merge: merge)));

  void _update(Iterable<String> ids, Map<String, dynamic> patch) {
    if (patch.isEmpty) return;
    _write(ids, (b, id) => b.update(_col('transactions').doc(id), patch));
  }

  void _delete(Iterable<String> ids) => _write(ids, (b, id) => b.delete(_col('transactions').doc(id)));

  @override
  void create(EntryResult entry) {
    if (entry.plan case final plan?) _set('installmentPlans', entry.id, plan);
    if (entry.recurrence case final recurrence?) _set('recurrences', entry.id, recurrence);
    _write(entry.transactions, (b, t) => b.set(_col('transactions').doc(t.id), t.toMap()));
  }

  @override
  void setPaid(Iterable<String> ids, {required bool paid}) => _update(ids, {
    'status': paid ? TxStatus.paid.name : TxStatus.pending.name,
    'paidAt': paid ? DateTime.now().toUtc().toIso8601String() : null,
  });

  /// Este e os próximos da mesma série. Exige conexão: o cache pode não ter a série toda.
  Future<List<String>> _following(Tx tx) async {
    final field = tx.recurrenceId != null ? 'recurrenceId' : 'planId';
    final snap = await _col('transactions').where(field, isEqualTo: tx.recurrenceId ?? tx.planId).get();
    if (snap.metadata.isFromCache) {
      throw const RepositoryException('Conecte-se à internet para alterar os próximos lançamentos da série.');
    }
    return [
      for (final d in snap.docs)
        if ((d.data()['competence'] as String).compareTo(tx.competence) >= 0) d.id,
    ];
  }

  @override
  Future<void> update(Tx tx, Map<String, dynamic> patch, Scope scope) async {
    if (scope == Scope.one) return _update([tx.id], patch);
    // Mês e pagamento são de cada lançamento; o resto vale para a série.
    final shared = {...patch}..removeWhere((k, _) => const {'status', 'paidAt', 'competence', 'date'}.contains(k));
    final ids = await _following(tx);
    _update([tx.id], patch);
    _update(ids.where((id) => id != tx.id), shared);
    if (tx.recurrenceId case final id?) {
      final series = {...shared}..remove('categoryId');
      if (series.isNotEmpty) _set('recurrences', id, series, merge: true);
    }
  }

  @override
  Future<List<Tx>> findFollowing(Tx tx) async {
    if (!inSeries(tx)) return const [];
    final snap = await _col('transactions').where('competence', isGreaterThanOrEqualTo: tx.competence).get();
    if (snap.metadata.isFromCache) {
      throw const RepositoryException('Sem conexão: agora só é possível excluir este lançamento.');
    }
    final all = [for (final d in snap.docs) Tx.fromMap(d.id, d.data())];
    return followingInSeries(tx, all)..removeWhere((t) => t.id == tx.id);
  }

  @override
  void delete(Tx tx, {List<Tx> following = const []}) {
    _delete([tx.id, for (final t in following) t.id]);
    if (following.isEmpty) return;
    if (tx.recurrenceId case final id?) {
      _set('recurrences', id, {'endCompetence': addMonths(tx.competence, -1)}, merge: true);
    }
  }

  @override
  void saveAccount(Account account) => _set('accounts', account.id, account.toMap());

  @override
  void saveCategory(Category category) => _set('categories', category.id, category.toMap());
}
