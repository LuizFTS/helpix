import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:google_sign_in/google_sign_in.dart';

/// Valores vindos de `--dart-define-from-file=env/dev.json` ou `env/prod.json`.
abstract final class Env {
  static const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
  static const appId = String.fromEnvironment('FIREBASE_APP_ID');
  static const senderId = String.fromEnvironment('FIREBASE_SENDER_ID');
  static const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
  static const serverClientId = String.fromEnvironment('GOOGLE_SERVER_CLIENT_ID');
  static const emulatorHost = String.fromEnvironment('EMULATOR_HOST');

  static bool get useEmulator => emulatorHost.isNotEmpty;
  static bool get isConfigured => apiKey.isNotEmpty && appId.isNotEmpty && projectId.isNotEmpty;
}

Future<void> initFirebase() async {
  await Firebase.initializeApp(
    options: const FirebaseOptions(
      apiKey: Env.apiKey,
      appId: Env.appId,
      messagingSenderId: Env.senderId,
      projectId: Env.projectId,
    ),
  );
  if (Env.useEmulator) {
    await FirebaseAuth.instance.useAuthEmulator(Env.emulatorHost, 9099);
    FirebaseFirestore.instance.useFirestoreEmulator(Env.emulatorHost, 8080);
  }
  FirebaseFirestore.instance.settings = FirebaseFirestore.instance.settings.copyWith(persistenceEnabled: true);
}

/// Identidade fictícia aceita só pelo emulador; a mesma de firebase/rules-tests/seed.mjs.
const _emulatorIdToken = '{"sub":"dev","email":"dev@helpix.test","email_verified":true,"name":"Dev Helpix"}';

Future<void> signIn() async {
  String? idToken = _emulatorIdToken;
  if (!Env.useEmulator) {
    await GoogleSignIn.instance.initialize(serverClientId: Env.serverClientId);
    try {
      idToken = (await GoogleSignIn.instance.authenticate()).authentication.idToken;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return;
      rethrow;
    }
  }
  await FirebaseAuth.instance.signInWithCredential(GoogleAuthProvider.credential(idToken: idToken));
}

Future<void> signOut() async {
  await FirebaseAuth.instance.signOut();
  if (!Env.useEmulator) {
    await GoogleSignIn.instance.initialize(serverClientId: Env.serverClientId);
    await GoogleSignIn.instance.signOut();
  }
}
