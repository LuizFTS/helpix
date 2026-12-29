import 'package:material_ui/material_ui.dart';

import '../../core/theme/theme.dart';
import '../../core/widgets/widgets.dart';
import '../../data/services/firebase_service.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  bool _busy = false;
  String? _error;

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await signIn();
    } catch (e) {
      if (mounted) setState(() => _error = 'Não foi possível entrar.\n$e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            const HelpixLogo(size: 72),
            const SizedBox(height: 16),
            Text('Helpix', style: HText.display(42)),
            const SizedBox(height: 8),
            Text(
              Env.isConfigured
                  ? 'Entre para ver suas finanças.'
                  : 'O Firebase não está configurado. Rode com --dart-define-from-file.',
              textAlign: TextAlign.center,
              style: HText.body.copyWith(color: HColors.muted),
            ),
            const SizedBox(height: 24),
            if (Env.isConfigured)
              FilledButton(
                onPressed: _busy ? null : _submit,
                child: Text(Env.useEmulator ? 'Entrar no emulador' : 'Entrar com Google'),
              ),
            if (_error case final error?)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(error, style: HText.body.copyWith(color: HColors.remainingText)),
              ),
          ],
        ),
      ),
    ),
  );
}
