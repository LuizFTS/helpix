import { describe, expect, it } from 'vitest'
import { addMonths, dueDate } from './competence'
import { buildEntries } from './entries'
import { formatBRL, parseBRL } from './money'
import { followingInSeries, recurrenceMonths, splitInstallments } from './series'
import { accountSummaries, categoryTotals, monthlySeries, monthSummary, projection } from './summary'

type Case = { fn: string; name: string; input: any; expected: unknown }

const run: Record<string, (i: any) => unknown> = {
  formatBRL: (i) => formatBRL(i.cents),
  parseBRL: (i) => parseBRL(i.text),
  addMonths: (i) => addMonths(i.competence, i.n),
  dueDate: (i) => dueDate(i.competence, i.day),
  splitInstallments: (i) => splitInstallments(i.totalCents, i.count),
  recurrenceMonths: (i) => recurrenceMonths(i.start, i.end),
  followingInSeries: (i) => followingInSeries(i.tx, i.transactions).map((t) => t.id),
  monthSummary: (i) => monthSummary(i.transactions, i.competence),
  accountSummaries: (i) => accountSummaries(i.transactions, i.accounts, i.competence),
  categoryTotals: (i) => categoryTotals(i.transactions, i.competence),
  monthlySeries: (i) => monthlySeries(i.transactions, i.from, i.count),
  buildEntries: (i) => buildEntries(i.draft, i.id, i.now),
  projection: (i) => projection(i.transactions, i.competence, i.months),
}

const files = import.meta.glob<Case[]>('../../../../../contracts/test-cases/*.json', { eager: true, import: 'default' })

it('encontra os contratos', () => expect(Object.keys(files).length).toBeGreaterThan(0))

for (const [file, cases] of Object.entries(files)) {
  describe(file.split('/').pop()!, () => {
    for (const c of cases) it(`${c.fn}: ${c.name}`, () => expect(run[c.fn](c.input)).toEqual(c.expected))
  })
}
