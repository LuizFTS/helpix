export type TxType = 'income' | 'expense'
export type TxStatus = 'planned' | 'pending' | 'paid'
export type AccountKind = 'card' | 'bank' | 'pix' | 'loan'

export interface Transaction {
  id: string
  description: string
  amountCents: number
  type: TxType
  /** Mês em que o lançamento aparece, `AAAA-MM`. */
  competence: string
  date: string | null
  accountId: string | null
  categoryId: string | null
  status: TxStatus
  paidAt: string | null
  planId: string | null
  installmentNumber: number | null
  installmentTotal: number | null
  recurrenceId: string | null
  source: 'app' | 'sheet' | 'csv'
  legacyKind?: 'fixed' | 'installment' | null
}

export interface Account {
  id: string
  name: string
  kind: AccountKind
  color: string | null
  dueDay: number | null
}

export interface Category {
  id: string
  name: string
  icon: string | null
  color: string | null
}

export interface InstallmentPlan {
  id: string
  description: string
  total: number
  firstCompetence: string
  installmentCents: number
  accountId: string | null
}

export interface Recurrence {
  id: string
  description: string
  amountCents: number
  accountId: string | null
  startCompetence: string
  endCompetence: string | null
}
