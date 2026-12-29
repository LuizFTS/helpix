import { addMonths } from './competence'
import { roundHalfAway } from './money'
import type { Account, Transaction } from './types'

const sum = (txs: Transaction[]) => txs.reduce((acc, t) => acc + t.amountCents, 0)
const inMonth = (txs: Transaction[], c: string, type: Transaction['type']) =>
  txs.filter((t) => t.competence === c && t.type === type)

function percentOf(part: number, total: number): number {
  if (total <= 0) return 0
  return Math.min(100, Math.max(0, roundHalfAway((part * 100) / total)))
}

export function monthSummary(transactions: Transaction[], competence: string) {
  const incomeCents = sum(inMonth(transactions, competence, 'income'))
  const expenses = inMonth(transactions, competence, 'expense')
  const expenseCents = sum(expenses)
  const paidCents = sum(expenses.filter((t) => t.status === 'paid'))
  const previous = sum(inMonth(transactions, addMonths(competence, -1), 'income'))
  return {
    incomeCents,
    expenseCents,
    balanceCents: incomeCents - expenseCents,
    paidCents,
    remainingCents: expenseCents - paidCents,
    /** Variação das entradas em milésimos (902 = +90,2%); `null` sem base de comparação. */
    incomeVariationPermille:
      previous > 0 ? roundHalfAway(((incomeCents - previous) * 1000) / previous) : null,
  }
}

export interface AccountSummary {
  accountId: string
  totalCents: number
  paidCents: number
  remainingCents: number
  percent: number
}

export function accountSummaries(transactions: Transaction[], accounts: Account[], competence: string): AccountSummary[] {
  const expenses = inMonth(transactions, competence, 'expense')
  return [...accounts]
    .sort((a, b) => (a.dueDay ?? 99) - (b.dueDay ?? 99) || (a.name < b.name ? -1 : a.name > b.name ? 1 : 0))
    .flatMap((a) => {
      const own = expenses.filter((t) => t.accountId === a.id)
      if (!own.length) return []
      const totalCents = sum(own)
      const paidCents = sum(own.filter((t) => t.status === 'paid'))
      return [{ accountId: a.id, totalCents, paidCents, remainingCents: totalCents - paidCents, percent: percentOf(paidCents, totalCents) }]
    })
}

export function categoryTotals(transactions: Transaction[], competence: string) {
  const expenses = inMonth(transactions, competence, 'expense')
  const total = sum(expenses)
  const byCategory = new Map<string | null, number>()
  for (const t of expenses) byCategory.set(t.categoryId, (byCategory.get(t.categoryId) ?? 0) + t.amountCents)
  return [...byCategory]
    .map(([categoryId, totalCents]) => ({ categoryId, totalCents, percent: percentOf(totalCents, total) }))
    .sort((a, b) => b.totalCents - a.totalCents)
}

export function monthlySeries(transactions: Transaction[], from: string, count: number) {
  return Array.from({ length: count }, (_, i) => {
    const competence = addMonths(from, i)
    return {
      competence,
      incomeCents: sum(inMonth(transactions, competence, 'income')),
      expenseCents: sum(inMonth(transactions, competence, 'expense')),
    }
  })
}

/** Saldo acumulado dos próximos meses, partindo de zero no mês seguinte. */
export function projection(transactions: Transaction[], competence: string, months: number) {
  let balanceCents = 0
  return monthlySeries(transactions, addMonths(competence, 1), months).map((m) => {
    balanceCents += m.incomeCents - m.expenseCents
    return { competence: m.competence, balanceCents }
  })
}
