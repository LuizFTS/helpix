import {
  collection, doc, getDocs, getDocsFromServer, onSnapshot, query, where, writeBatch,
  type DocumentData, type QueryDocumentSnapshot, type WriteBatch,
} from 'firebase/firestore'
import { addMonths } from '../domain/competence'
import type { EntryResult } from '../domain/entries'
import { followingInSeries, inSeries } from '../domain/series'
import type { Account, Category, Transaction } from '../domain/types'
import { db } from './firebase'

export const COLLECTIONS = ['transactions', 'accounts', 'categories', 'installmentPlans', 'recurrences'] as const
type CollectionName = (typeof COLLECTIONS)[number]
export type TxPatch = Partial<Omit<Transaction, 'id'>>
export type Scope = 'one' | 'following'
type OnError = (e: Error) => void

const MONTHS_BACK = 6
const MONTHS_AHEAD = 6
const BATCH_LIMIT = 400

const TX_DEFAULTS = {
  date: null, accountId: null, categoryId: null, paidAt: null, planId: null,
  installmentNumber: null, installmentTotal: null, recurrenceId: null, source: 'app',
}

const toTransaction = (d: QueryDocumentSnapshot) => ({ ...TX_DEFAULTS, ...d.data(), id: d.id }) as Transaction

export class Repository {
  constructor(private uid: string, private onError: OnError) {}

  private col(name: CollectionName) {
    return collection(db, 'users', this.uid, name)
  }
  private ref(name: CollectionName, id: string) {
    return doc(this.col(name), id)
  }
  newId() {
    return doc(this.col('transactions')).id
  }

  /** Meses em volta do selecionado: o bastante para a série histórica e a projeção. */
  watchTransactions(competence: string, next: (txs: Transaction[]) => void) {
    const q = query(
      this.col('transactions'),
      where('competence', '>=', addMonths(competence, -MONTHS_BACK)),
      where('competence', '<=', addMonths(competence, MONTHS_AHEAD)),
    )
    return onSnapshot(q, (s) => next(s.docs.map(toTransaction)), this.onError)
  }
  watchAccounts(next: (items: Account[]) => void) {
    return onSnapshot(this.col('accounts'), (s) => next(s.docs.map((d) => ({ color: null, dueDay: null, ...d.data(), id: d.id }) as Account)), this.onError)
  }
  watchCategories(next: (items: Category[]) => void) {
    return onSnapshot(this.col('categories'), (s) => next(s.docs.map((d) => ({ icon: null, color: null, ...d.data(), id: d.id }) as Category)), this.onError)
  }

  /**
   * Grava em lotes sem esperar o servidor: offline, a promessa do Firestore só
   * resolve quando a conexão volta, mas a tela já reflete a mudança local.
   */
  private write<T>(items: T[], apply: (batch: WriteBatch, item: T) => void) {
    for (let i = 0; i < items.length; i += BATCH_LIMIT) {
      const batch = writeBatch(db)
      for (const item of items.slice(i, i + BATCH_LIMIT)) apply(batch, item)
      batch.commit().catch(this.onError)
    }
  }

  private save(name: CollectionName, item: { id: string }) {
    const { id, ...data } = item
    this.write([data as DocumentData], (b, d) => b.set(this.ref(name, id), d))
  }
  saveAccount = (a: Account) => this.save('accounts', a)
  saveCategory = (c: Category) => this.save('categories', c)
  remove = (name: 'accounts' | 'categories', id: string) => this.write([id], (b) => b.delete(this.ref(name, id)))

  async isUsed(field: 'accountId' | 'categoryId', id: string) {
    return !(await getDocsFromServer(query(this.col('transactions'), where(field, '==', id)))).empty
  }

  create({ transactions, plan, recurrence }: EntryResult) {
    if (plan) this.save('installmentPlans', plan)
    if (recurrence) this.save('recurrences', recurrence)
    this.write(transactions, (b, { id, ...data }) => b.set(this.ref('transactions', id), data))
  }

  updateMany(ids: string[], patch: TxPatch) {
    this.write(ids, (b, id) => b.update(this.ref('transactions', id), patch))
  }
  setPaid(ids: string[], paid: boolean) {
    this.updateMany(ids, { status: paid ? 'paid' : 'pending', paidAt: paid ? new Date().toISOString() : null })
  }
  private deleteMany(ids: string[]) {
    this.write(ids, (b, id) => b.delete(this.ref('transactions', id)))
  }

  /** Este e os próximos da mesma série. Exige conexão: o cache pode não ter a série toda. */
  private async following(tx: Transaction): Promise<string[]> {
    const field = tx.recurrenceId ? 'recurrenceId' : 'planId'
    const snap = await getDocs(query(this.col('transactions'), where(field, '==', tx[field])))
    if (snap.metadata.fromCache) throw new Error('Conecte-se à internet para alterar os próximos lançamentos da série.')
    return snap.docs.filter((d) => d.data().competence >= tx.competence).map((d) => d.id)
  }

  async update(tx: Transaction, patch: TxPatch, scope: Scope) {
    if (scope === 'one') return this.updateMany([tx.id], patch)
    // Mês, parcela e pagamento são de cada lançamento; o resto vale para a série.
    const { status, paidAt, competence, date, installmentNumber, installmentTotal, ...shared } = patch
    const ids = await this.following(tx)
    this.updateMany([tx.id], patch)
    this.updateMany(ids.filter((id) => id !== tx.id), shared)
    if (tx.recurrenceId) {
      const { description, amountCents, accountId } = { ...tx, ...shared }
      this.write([tx.recurrenceId], (b, id) => b.set(this.ref('recurrences', id), { description, amountCents, accountId }, { merge: true }))
    }
  }

  /** Os demais lançamentos das séries, do mês de cada item em diante. Exige conexão, como `following`. */
  async findFollowing(items: Transaction[]): Promise<Transaction[]> {
    const series = items.filter(inSeries)
    if (!series.length) return []
    const from = series.reduce((min, t) => (t.competence < min ? t.competence : min), series[0].competence)
    const snap = await getDocs(query(this.col('transactions'), where('competence', '>=', from)))
    if (snap.metadata.fromCache) throw new Error('Sem conexão: agora só é possível excluir o que foi selecionado.')
    const all = snap.docs.map(toTransaction)
    const selected = new Set(items.map((t) => t.id))
    const found = new Map(series.flatMap((tx) => followingInSeries(tx, all)).map((t) => [t.id, t]))
    return [...found.values()].filter((t) => !selected.has(t.id))
  }

  /** Com `following`, as recorrências dos itens também se encerram no mês anterior. */
  delete(items: Transaction[], following: Transaction[] = []) {
    this.deleteMany([...items, ...following].map((t) => t.id))
    if (!following.length) return
    this.write(items.filter((t) => t.recurrenceId), (b, t) =>
      b.set(this.ref('recurrences', t.recurrenceId!), { endCompetence: addMonths(t.competence, -1) }, { merge: true }))
  }

  /** Linhas com ID atualizam só os campos do CSV e preservam o vínculo com a série. */
  importRows(rows: (TxPatch & { id: string | null })[]) {
    this.write(rows, (b, { id, ...data }) =>
      id
        ? b.set(this.ref('transactions', id), data, { merge: true })
        : b.set(this.ref('transactions', this.newId()), { ...TX_DEFAULTS, ...data, source: 'csv' }))
  }

  /** Lê tudo do servidor, para o backup nunca sair incompleto do cache. */
  async exportAll() {
    const entries = await Promise.all(
      COLLECTIONS.map(async (name) => {
        const snap = await getDocsFromServer(this.col(name))
        return [name, Object.fromEntries(snap.docs.map((d) => [d.id, d.data()]))] as const
      }),
    )
    return { version: 1, exportedAt: new Date().toISOString(), ...Object.fromEntries(entries) }
  }
}
