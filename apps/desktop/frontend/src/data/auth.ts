import { GoogleAuthProvider, signInWithCredential } from 'firebase/auth'
import { AuthService } from '../../bindings/helpix/apps/desktop/services'
import { auth, useEmulator } from './firebase'

/** Identidade fictícia aceita só pelo emulador; a mesma de firebase/rules-tests/seed.mjs. */
const EMULATOR_ID_TOKEN = JSON.stringify({ sub: 'dev', email: 'dev@helpix.test', email_verified: true, name: 'Dev Helpix' })

export async function signIn(): Promise<void> {
  const idToken = useEmulator
    ? EMULATOR_ID_TOKEN
    : await AuthService.SignIn(import.meta.env.VITE_GOOGLE_DESKTOP_CLIENT_ID ?? '', import.meta.env.VITE_GOOGLE_DESKTOP_CLIENT_SECRET ?? '')
  await signInWithCredential(auth, GoogleAuthProvider.credential(idToken))
}
