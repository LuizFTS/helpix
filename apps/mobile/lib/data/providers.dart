import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../domain/calculators/competence.dart';
import '../domain/models/models.dart';
import 'repositories/repository.dart';

typedef AppUser = ({String uid, String name, String email});

final userProvider = StreamProvider<AppUser?>(
  (ref) => FirebaseAuth.instance.authStateChanges().map(
    (u) => u == null ? null : (uid: u.uid, name: u.displayName ?? u.email ?? 'Você', email: u.email ?? ''),
  ),
);

class NoticeNotifier extends Notifier<String?> {
  @override
  String? build() => null;
  void show(Object message) => state = '$message';
  void clear() => state = null;
}

final noticeProvider = NotifierProvider<NoticeNotifier, String?>(NoticeNotifier.new);

/// Só é lido dentro da área autenticada.
final repositoryProvider = Provider<Repository>((ref) {
  final uid = ref.watch(userProvider.select((u) => u.value?.uid));
  if (uid == null) throw StateError('repositório sem usuário');
  return FirestoreRepository(FirebaseFirestore.instance, uid, ref.read(noticeProvider.notifier).show);
});

class CompetenceNotifier extends Notifier<String> {
  @override
  String build() => currentCompetence();
  void move(int months) => state = addMonths(state, months);
}

final competenceProvider = NotifierProvider<CompetenceNotifier, String>(CompetenceNotifier.new);

final transactionsProvider = StreamProvider.autoDispose<TxSnapshot>(
  (ref) => ref.watch(repositoryProvider).watchTransactions(ref.watch(competenceProvider)),
);
final accountsProvider = StreamProvider<List<Account>>((ref) => ref.watch(repositoryProvider).watchAccounts());
final categoriesProvider = StreamProvider<List<Category>>((ref) => ref.watch(repositoryProvider).watchCategories());
