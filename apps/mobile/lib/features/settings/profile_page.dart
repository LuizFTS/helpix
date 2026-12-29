import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/providers.dart';
import '../../data/services/firebase_service.dart';
import '../../domain/models/models.dart';

class ProfilePage extends ConsumerWidget {
  const ProfilePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final user = ref.watch(userProvider).value;
    final accounts = ref.watch(accountsProvider).value ?? const <Account>[];
    final categories = ref.watch(categoriesProvider).value ?? const <Category>[];
    final repo = ref.watch(repositoryProvider);

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
        children: [
          Text(user?.name ?? '', style: HText.headline),
          Text(user?.email ?? '', style: HText.body.copyWith(color: HColors.muted)),
          const SizedBox(height: 24),
          HCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Contas e bancos', style: HText.title),
                for (final a in accounts)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(a.name, style: HText.titleSm),
                    subtitle: Text([a.kindLabel, if (a.dueDay != null) 'vence dia ${a.dueDay}'].join(' · ')),
                    trailing: const Icon(Icons.edit_outlined, size: 18),
                    onTap: () => _editAccount(context, ref, a),
                  ),
                TextButton.icon(
                  onPressed: () => _editAccount(context, ref, null),
                  icon: const Icon(Icons.add),
                  label: const Text('Nova conta'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          HCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Categorias', style: HText.title),
                const SizedBox(height: 12),
                Wrap(spacing: 6, runSpacing: 6, children: [for (final c in categories) Pill(c.name)]),
                TextButton.icon(
                  onPressed: () async {
                    final name = await showDialog<String>(context: context, builder: (_) => const _CategoryDialog());
                    if (name != null && !categories.any((c) => c.name.toLowerCase() == name.toLowerCase())) {
                      repo.saveCategory(Category(id: repo.newId(), name: name));
                    }
                  },
                  icon: const Icon(Icons.add),
                  label: const Text('Nova categoria'),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          TextButton.icon(onPressed: signOut, icon: const Icon(Icons.logout), label: const Text('Sair')),
        ],
      ),
    );
  }

  Future<void> _editAccount(BuildContext context, WidgetRef ref, Account? account) async {
    final repo = ref.read(repositoryProvider);
    final saved = await showDialog<Account>(
      context: context,
      builder: (_) => _AccountDialog(id: account?.id ?? repo.newId(), account: account),
    );
    if (saved != null) repo.saveAccount(saved);
  }
}

class _CategoryDialog extends StatefulWidget {
  const _CategoryDialog();

  @override
  State<_CategoryDialog> createState() => _CategoryDialogState();
}

class _CategoryDialogState extends State<_CategoryDialog> {
  String _name = '';

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Nova categoria'),
    content: TextField(autofocus: true, maxLength: 60, onChanged: (v) => setState(() => _name = v.trim())),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      TextButton(onPressed: _name.isEmpty ? null : () => Navigator.pop(context, _name), child: const Text('Salvar')),
    ],
  );
}

class _AccountDialog extends StatefulWidget {
  const _AccountDialog({required this.id, this.account});

  final String id;
  final Account? account;

  @override
  State<_AccountDialog> createState() => _AccountDialogState();
}

class _AccountDialogState extends State<_AccountDialog> {
  late String _name = widget.account?.name ?? '';
  late AccountKind _kind = widget.account?.kind ?? AccountKind.card;
  late int? _dueDay = widget.account?.dueDay;

  Account get _value =>
      Account(id: widget.id, name: _name.trim(), kind: _kind, color: widget.account?.color, dueDay: _dueDay);

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(widget.account == null ? 'Nova conta' : 'Editar conta'),
    content: SingleChildScrollView(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        spacing: 12,
        children: [
          TextFormField(
            initialValue: _name,
            maxLength: 60,
            decoration: const InputDecoration(labelText: 'Nome', counterText: ''),
            onChanged: (v) => setState(() => _name = v),
          ),
          DropdownButtonFormField(
            initialValue: _kind,
            decoration: const InputDecoration(labelText: 'Tipo'),
            items: [
              for (final k in AccountKind.values)
                DropdownMenuItem(value: k, child: Text(Account(id: '', name: '', kind: k).kindLabel)),
            ],
            onChanged: (v) => setState(() => _kind = v!),
          ),
          DropdownButtonFormField<int?>(
            initialValue: _dueDay,
            decoration: const InputDecoration(labelText: 'Vencimento'),
            items: [
              const DropdownMenuItem(child: Text('Sem vencimento')),
              for (var d = 1; d <= 31; d++) DropdownMenuItem(value: d, child: Text('Dia $d')),
            ],
            onChanged: (v) => setState(() => _dueDay = v),
          ),
        ],
      ),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancelar')),
      TextButton(
        onPressed: _name.trim().isEmpty ? null : () => Navigator.pop(context, _value),
        child: const Text('Salvar'),
      ),
    ],
  );
}
