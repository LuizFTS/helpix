import { addMonths } from './competence'
import { recurrenceMonths, splitInstallments } from './series'
import type { InstallmentPlan, Recurrence, Transaction, TxType } from './types'

export interface EntryDraft {
  description: string
  /** Valor total; em parcelados, a soma de todas as parcelas. */
  amountCents: number
  type: TxType
  competence: string
  date: string | null
  accountId: string | null
  categoryId: string | null
  paid: boolean
  frequency: 'once' | 'fixed' | 'installments'
  installments: number
}

export interface EntryResult {
  transactions: Transaction[]
  plan: InstallmentPlan | null
  recurrence: Recurrence | null
}

/** Gera os lançamentos de uma vez. "Já está pago" vale só para o primeiro. */
export function buildEntries(draft: EntryDraft, id: string, now: string): EntryResult {
  const { description, type, competence, accountId, categoryId } = draft
  const make = (txId: string, index: number, month: string, amountCents: number): Transaction => {
    const paid = draft.paid && index === 0
    return {
      id: txId,
      description,
      amountCents,
      type,
      competence: month,
      date: index === 0 ? draft.date : null,
      accountId,
      categoryId,
      status: paid ? 'paid' : amountCents === 0 ? 'planned' : 'pending',
      paidAt: paid ? now : null,
      planId: null,
      installmentNumber: null,
      installmentTotal: null,
      recurrenceId: null,
      source: 'app',
    }
  }

  if (draft.frequency === 'installments') {
    const total = draft.installments
    const amounts = splitInstallments(draft.amountCents, total)
    return {
      transactions: amounts.map((cents, i) => ({
        ...make(`${id}-${i + 1}`, i, addMonths(competence, i), cents),
        planId: id,
        installmentNumber: i + 1,
        installmentTotal: total,
      })),
      plan: { id, description, total, firstCompetence: competence, installmentCents: amounts[total - 1], accountId },
      recurrence: null,
    }
  }
  if (draft.frequency === 'fixed') {
    return {
      transactions: recurrenceMonths(competence, null).map((month, i) => ({
        ...make(`${id}-${month}`, i, month, draft.amountCents),
        recurrenceId: id,
      })),
      plan: null,
      recurrence: { id, description, amountCents: draft.amountCents, accountId, startCompetence: competence, endCompetence: null },
    }
  }
  return { transactions: [make(id, 0, competence, draft.amountCents)], plan: null, recurrence: null }
}
