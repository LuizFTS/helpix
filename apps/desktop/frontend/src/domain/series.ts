import { addMonths } from './competence'
import type { Transaction } from './types'

export const RECURRENCE_HORIZON = 24

/** Divide o total em parcelas que somam exatamente o total. */
export function splitInstallments(totalCents: number, count: number): number[] {
  const sign = totalCents < 0 ? -1 : 1
  const abs = Math.abs(totalCents)
  const base = Math.floor(abs / count)
  const extra = abs % count
  return Array.from({ length: count }, (_, i) => sign * (base + (i < extra ? 1 : 0)))
}

export function recurrenceMonths(start: string, end: string | null): string[] {
  const months: string[] = []
  for (let i = 0; i < RECURRENCE_HORIZON; i++) {
    const c = addMonths(start, i)
    if (end && c > end) break
    months.push(c)
  }
  return months
}

export const inSeries = (t: Transaction) => Boolean(t.recurrenceId || t.planId || (t.installmentTotal ?? 0) > 1)

/** As parcelas da planilha não têm vínculo entre si, e a descrição pode terminar em "- 3/6". */
const seriesName = (t: Transaction) => t.description.replace(/\s*-?\s*\d+\/\d+\s*$/, '').replace(/\s+/g, ' ').trim().toLowerCase()

/** O lançamento e os demais da série no mesmo mês ou depois. Meses anteriores nunca entram. */
export function followingInSeries(tx: Transaction, transactions: Transaction[]): Transaction[] {
  const same = (t: Transaction) => {
    if (t.id === tx.id) return true
    if (t.competence < tx.competence || !inSeries(tx)) return false
    if (tx.recurrenceId) return t.recurrenceId === tx.recurrenceId
    if (tx.planId) return t.planId === tx.planId
    return !t.planId && !t.recurrenceId && t.type === tx.type && t.accountId === tx.accountId && t.installmentTotal === tx.installmentTotal && seriesName(t) === seriesName(tx)
  }
  return transactions.filter(same)
}
