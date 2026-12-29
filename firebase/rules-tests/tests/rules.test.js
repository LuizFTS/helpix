import { readFileSync } from 'node:fs'
import { assertFails, assertSucceeds, initializeTestEnvironment } from '@firebase/rules-unit-testing'
import { collection, deleteDoc, doc, getDoc, getDocs, query, setDoc, where } from 'firebase/firestore'
import { afterAll, beforeAll, beforeEach, describe, it } from 'vitest'

let env
const tx = { description: 'Mercado', amountCents: 799, type: 'expense', competence: '2026-12', accountId: 'nu', status: 'pending', source: 'app' }

beforeAll(async () => {
  env = await initializeTestEnvironment({
    projectId: 'demo-helpix-rules',
    firestore: { rules: readFileSync(new URL('../../firestore.rules', import.meta.url), 'utf8') },
  })
})
beforeEach(async () => {
  await env.clearFirestore()
  await env.withSecurityRulesDisabled((c) => setDoc(doc(c.firestore(), 'users/ana/transactions/t1'), tx))
})
afterAll(() => env?.cleanup())

describe('users/{uid}', () => {
  it('a dona lê, consulta, grava e apaga os próprios dados', async () => {
    const db = env.authenticatedContext('ana').firestore()
    await assertSucceeds(getDoc(doc(db, 'users/ana/transactions/t1')))
    await assertSucceeds(getDocs(query(collection(db, 'users/ana/transactions'), where('competence', '==', '2026-12'))))
    await assertSucceeds(setDoc(doc(db, 'users/ana/accounts/nu'), { name: 'Nubank', kind: 'card' }))
    await assertSucceeds(deleteDoc(doc(db, 'users/ana/transactions/t1')))
  })

  it('outro usuário autenticado não lê nem grava', async () => {
    const db = env.authenticatedContext('bia').firestore()
    await assertFails(getDoc(doc(db, 'users/ana/transactions/t1')))
    await assertFails(getDocs(collection(db, 'users/ana/transactions')))
    await assertFails(setDoc(doc(db, 'users/ana/transactions/t2'), tx))
    await assertFails(deleteDoc(doc(db, 'users/ana/transactions/t1')))
  })

  it('sem login nada é acessível', async () => {
    const db = env.unauthenticatedContext().firestore()
    await assertFails(getDoc(doc(db, 'users/ana/transactions/t1')))
    await assertFails(setDoc(doc(db, 'users/ana/transactions/t2'), tx))
  })

  it('fora de users/ nada é acessível', async () => {
    const db = env.authenticatedContext('ana').firestore()
    await assertFails(getDoc(doc(db, 'config/global')))
    await assertFails(setDoc(doc(db, 'config/global'), { a: 1 }))
  })
})
