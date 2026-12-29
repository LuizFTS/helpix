// Preenche o emulador com dados fictícios parecidos com o design. Nunca fala com um projeto real.
import { initializeApp } from 'firebase/app'
import { connectAuthEmulator, getAuth, GoogleAuthProvider, signInWithCredential } from 'firebase/auth'
import { connectFirestoreEmulator, doc, getFirestore, terminate, writeBatch } from 'firebase/firestore'

const app = initializeApp({ apiKey: 'demo', projectId: 'demo-helpix' })
const auth = getAuth(app)
connectAuthEmulator(auth, 'http://127.0.0.1:9099', { disableWarnings: true })
const db = getFirestore(app)
connectFirestoreEmulator(db, '127.0.0.1', 8080)

const token = JSON.stringify({ sub: 'dev', email: 'dev@helpix.test', email_verified: true, name: 'Dev Helpix' })
const { user } = await signInWithCredential(auth, GoogleAuthProvider.credential(token))

const now = new Date()
const month = (n) => {
  const d = new Date(Date.UTC(now.getFullYear(), now.getMonth() + n, 1))
  return d.toISOString().slice(0, 7)
}
const batch = writeBatch(db)
const put = (col, id, data) => batch.set(doc(db, 'users', user.uid, col, id), data)

for (const [id, name, kind, dueDay] of [['nubank', 'Nubank', 'card', 10], ['mercado-pago', 'Mercado Pago', 'card', 12], ['emprestimo', 'Empréstimos', 'loan', 15], ['itau', 'Itaú', 'card', 18], ['santander', 'Santander', 'card', 20]]) put('accounts', id, { name, kind, color: null, dueDay })
for (const name of ['Alimentação', 'Educação', 'Equipamentos', 'Lazer', 'Moradia', 'Saúde', 'Transporte']) put('categories', name, { name, icon: null, color: null })

const tx = (id, n, description, amountCents, accountId, paid, extra = {}) =>
  put('transactions', id, {
    description, amountCents, type: accountId ? 'expense' : 'income', competence: month(n), date: null, accountId, categoryId: null,
    status: paid ? 'paid' : 'pending', paidAt: paid ? now.toISOString() : null, planId: null, installmentNumber: null, installmentTotal: null,
    recurrenceId: null, source: 'app', ...extra,
  })

const history = [[742000, 689000], [785000, 712000], [691000, 654000], [810000, 743000], [524938, 589000]]
history.forEach(([income, expense], i) => {
  tx(`h${i}-in`, i - 5, 'Salário', income, null, true)
  tx(`h${i}-out`, i - 5, 'Despesas do mês', expense, 'nubank', true)
})
const part = (installmentNumber, installmentTotal) => ({ installmentNumber, installmentTotal })
tx('salario', 0, 'Salário', 998432, null, true)
tx('streaming', 0, 'Assinatura Streaming', 5990, 'nubank', true, { categoryId: 'Lazer' })
tx('nu-mercado', 0, 'Mercado da esquina', 60033, 'nubank', true, { categoryId: 'Alimentação' })
tx('mp-1', 0, 'Celular', 95117, 'mercado-pago', true, { categoryId: 'Equipamentos', ...part(4, 10) })
tx('mp-2', 0, 'Compras Mercado Livre', 50000, 'mercado-pago', false, { categoryId: 'Equipamentos', ...part(2, 5) })
tx('fin', 0, 'Financiamento Imobiliário', 318271, 'emprestimo', true, { categoryId: 'Moradia', ...part(37, 60) })
tx('cred', 0, 'Crédito Pessoal', 160000, 'emprestimo', false, part(14, 24))
tx('it-1', 0, 'Supermercado Extra', 48290, 'itau', true, { categoryId: 'Alimentação' })
tx('it-3', 0, 'Farmácia Drogasil', 16710, 'itau', true, { categoryId: 'Saúde' })
tx('it-4', 0, 'Notebook Trabalho', 55000, 'itau', true, { categoryId: 'Equipamentos', ...part(6, 12) })
tx('it-5', 0, 'Restaurante Bráz', 21984, 'itau', false, { categoryId: 'Alimentação' })
tx('it-6', 0, 'Curso de Inglês', 35000, 'itau', false, { categoryId: 'Educação', ...part(4, 10) })
for (let i = 0; i < 16; i++) tx(`voo-${i + 3}`, i, 'Passagem Aérea Azul', 34850, 'itau', false, { categoryId: 'Transporte', planId: 'voo', ...part(i + 3, 18) })
put('installmentPlans', 'voo', { description: 'Passagem Aérea Azul', total: 18, firstCompetence: month(-2), installmentCents: 34850, accountId: 'itau' })
tx('sa-1', 0, 'Conta de luz', 28822, 'santander', true, { categoryId: 'Moradia' })
for (let i = 1; i <= 6; i++) {
  tx(`f${i}-in`, i, 'Salário', 750000, null, false, { status: 'planned' })
  tx(`f${i}-out`, i, 'Despesas previstas', 600000, 'nubank', false, { status: 'planned' })
}
await batch.commit()
console.log(`Emulador pronto. Usuário dev@helpix.test, uid ${user.uid}`)
await terminate(db)
process.exit(0)
