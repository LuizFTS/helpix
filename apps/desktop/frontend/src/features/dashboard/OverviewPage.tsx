import { addMonths, monthShortYear } from '../../domain/competence'
import { formatBRL } from '../../domain/money'
import { categoryTotals, monthlySeries, projection } from '../../domain/summary'
import { useStore } from '../../store'
import { Money, PageHeader, Progress } from '../../ui'
import { MonthsChart, ProjectionChart } from './charts'

export function OverviewPage() {
  const { transactions, accounts, categories, competence } = useStore()
  const future = projection(transactions, competence, 6)
  const last = future[future.length - 1]
  const loanAccounts = new Set(accounts.filter((a) => a.kind === 'loan').map((a) => a.id))
  const loans = transactions.filter((t) => t.competence === competence && t.accountId && loanAccounts.has(t.accountId) && t.installmentTotal)

  return (
    <>
      <PageHeader title="Visão geral" subtitle="Tendência, projeção e para onde o dinheiro vai" />
      <main className="grid grid-cols-2 items-start gap-6 px-6 pb-6">
        <MonthsChart data={monthlySeries(transactions, addMonths(competence, -5), 6)} />
        <section className="card flex flex-col gap-2 p-5">
          <h2>Projeção de saldo</h2>
          <p className="text-xs text-muted">Soma dos próximos 6 meses já lançados, sem o saldo atual</p>
          <p className="flex items-baseline gap-2">
            <Money cents={last.balanceCents} className={last.balanceCents < 0 ? 'text-remaining-text' : 'text-primary-text'} />
            <span className="text-xs text-muted">em {monthShortYear(last.competence)}</span>
          </p>
          <ProjectionChart data={future} />
        </section>
        <section className="card flex flex-col gap-4 p-5">
          <h2>Despesas por categoria</h2>
          {categoryTotals(transactions, competence).map((c) => {
            const name = categories.find((x) => x.id === c.categoryId)?.name ?? 'Sem categoria'
            return (
              <div key={c.categoryId ?? ''} className="flex flex-col gap-1">
                <div className="flex justify-between">
                  <span className="font-bold">{name}</span>
                  <span className="text-xs text-muted">{formatBRL(c.totalCents)} · {c.percent}%</span>
                </div>
                <Progress percent={c.percent} label={name} />
              </div>
            )
          })}
        </section>
        <section className="card flex flex-col gap-4 p-5">
          <h2>Empréstimos em andamento</h2>
          {loans.length === 0 && <p className="text-muted">Nenhum empréstimo com parcelas neste mês.</p>}
          {loans.map((t) => {
            const percent = Math.round((t.installmentNumber! * 100) / t.installmentTotal!)
            const left = t.installmentTotal! - t.installmentNumber!
            return (
              <div key={t.id} className="flex flex-col gap-2">
                <div className="flex items-start justify-between gap-3">
                  <div>
                    <p className="font-bold">{t.description}</p>
                    <p className="text-xs text-muted">Parcela {t.installmentNumber} de {t.installmentTotal}</p>
                  </div>
                  <Money cents={t.amountCents} size="sm" />
                </div>
                <Progress percent={percent} label={t.description} />
                <p className="text-xs text-muted">{left === 0 ? 'Última parcela' : `Restam ${left} parcelas depois desta`}</p>
              </div>
            )
          })}
        </section>
      </main>
    </>
  )
}
