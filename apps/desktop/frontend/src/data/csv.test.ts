import { expect, it } from 'vitest'
import { buildEntries } from '../domain/entries'
import type { Account, Category } from '../domain/types'
import { fromCsv, toCsv } from './csv'

const accounts: Account[] = [{ id: 'nu', name: 'Nubank', kind: 'card', color: null, dueDay: 10 }]
const categories: Category[] = [{ id: 'c', name: 'Lazer', icon: null, color: null }]
const { transactions } = buildEntries(
  { description: 'Loja; "a"\nlinha', amountCents: -1230, type: 'expense', competence: '2026-12', date: '2026-12-05', accountId: 'nu', categoryId: 'c', paid: true, frequency: 'installments', installments: 2 },
  'x', '2026-12-05T00:00:00.000Z',
)

it('exporta e importa sem perder dados', () => {
  const { rows, errors } = fromCsv(toCsv(transactions, accounts, categories), accounts, categories)
  expect(errors).toEqual([])
  expect(rows).toHaveLength(2)
  rows.forEach((r, i) => expect(transactions[i]).toMatchObject(r))
})

it('aponta a linha com problema', () => {
  const csv = toCsv(transactions, accounts, categories)
  expect(fromCsv(csv, [], categories).errors).toEqual(['Linha 2: conta "Nubank" não existe', 'Linha 3: conta "Nubank" não existe'])
  expect(fromCsv('a;b\n1;2', accounts, categories).errors).toHaveLength(1)
})
