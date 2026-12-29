import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/router/router.dart';
import 'core/theme/theme.dart';
import 'data/providers.dart';
import 'data/services/firebase_service.dart';
import 'features/settings/login_page.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Env.isConfigured) await initFirebase();
  runApp(ProviderScope(child: Env.isConfigured ? const HelpixApp() : const _Unconfigured()));
}

class _Unconfigured extends StatelessWidget {
  const _Unconfigured();

  @override
  Widget build(BuildContext context) => MaterialApp(theme: helpixTheme(), home: const LoginPage());
}

class HelpixApp extends ConsumerStatefulWidget {
  const HelpixApp({super.key});

  @override
  ConsumerState<HelpixApp> createState() => _HelpixAppState();
}

class _HelpixAppState extends ConsumerState<HelpixApp> {
  final _messenger = GlobalKey<ScaffoldMessengerState>();
  final _router = createRouter();

  @override
  void dispose() {
    _router.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(noticeProvider, (_, notice) {
      if (notice == null) return;
      _messenger.currentState?.showSnackBar(SnackBar(content: Text(notice)));
      ref.read(noticeProvider.notifier).clear();
    });
    final user = ref.watch(userProvider);
    if (user.value == null) {
      return MaterialApp(
        title: 'Helpix',
        theme: helpixTheme(),
        home: user.isLoading ? const Scaffold() : const LoginPage(),
      );
    }
    return MaterialApp.router(
      title: 'Helpix',
      theme: helpixTheme(),
      scaffoldMessengerKey: _messenger,
      routerConfig: _router,
    );
  }
}
