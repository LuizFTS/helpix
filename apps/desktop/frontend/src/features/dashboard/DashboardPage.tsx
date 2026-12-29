import { Link } from '@tanstack/react-router'
import { Plus } from 'lucide-react'
import { addMonths, dayMonth, dueDate } from '../../domain/competence'
import { accountSummaries, monthlySeries, monthSummary } from '../../domain/summary'
import { openComposer, useStore } from '../../store'
import { Empty, KIND_LABEL, Money, PageHeader, PaidRemaining, Progress } from '../../ui'
import { MonthsChart } from './charts'

export function formatVariation(permille: number) {
  return `${permille > 0 ? '+' : ''}${(permille / 10).toLocaleString('pt-BR', { minimumFractionDigits: 1 })}%`
}

function Indicator({ label, cents, tone, badge }: { label: string; cents: number; tone?: string; badge?: string }) {
  return (
    <article className="card flex flex-col justify-between gap-3 p-5">
      <div className="flex min-h-6 items-center justify-between gap-2 text-xs font-semibold text-muted">
        {label}
        {badge && <span title="Em relação ao mês anterior" className="rounded-full bg-primary-container px-2 py-1 text-on-primary-container">{badge}</span>}
      </div>
      <Money cents={cents} className={tone} />
    </article>
  )
}

export function DashboardPage() {
  const { transactions, accounts, competence } = useStore()
  const summary = monthSummary(transactions, competence)
  const byAccount = accountSummaries(transactions, accounts, competence).map((s) => ({ ...s, account: accounts.find((a) => a.id === s.accountId)! }))
  const due = byAccount.filter((s) => s.remainingCents > 0)
  const variation = summary.incomeVariationPermille

  return (
    <>
      <PageHeader title="Resumo financeiro" subtitle="Entradas, faturas e vencimentos do mês">
        <button type="button" className="btn-primary" onClick={openComposer}><Plus size={18} />Novo lançamento</button>
      </PageHeader>
      <main className="flex flex-col gap-6 px-6 pb-6">
        <section aria-label="Indicadores do mês" className="grid grid-cols-4 gap-4">
          <Indicator label="Entradas" cents={summary.incomeCents} badge={variation === null ? undefined : formatVariation(variation)} />
          <Indicator label="Despesas" cents={summary.expenseCents} />
          <Indicator label="Saldo" cents={summary.balanceCents} tone={summary.balanceCents < 0 ? 'text-remaining-text' : 'text-primary-text'} />
          <Indicator label="Restante a pagar" cents={summary.remainingCents} tone={summary.remainingCents > 0 ? 'text-remaining-text' : ''} />
        </section>
        <div className="grid grid-cols-12 items-start gap-6">
          <section className="col-span-7 flex flex-col gap-3">
            <h2>Por banco</h2>
            {byAccount.length ? (
              <div className="grid grid-cols-2 gap-4">
                {byAccount.map(({ account, ...s }) => (
                  <Link key={account.id} to="/cartoes" search={{ conta: account.id }} className="card flex flex-col justify-between gap-3 p-5 transition-transform hover:-translate-y-0.5">
                    <div className="flex items-start justify-between gap-2">
                      <div className="min-w-0">
                        <h3 className="truncate text-base font-bold">{account.name}</h3>
                        <p className="text-xs text-muted">{KIND_LABEL[account.kind]}{account.dueDay && ` · Vence ${dayMonth(dueDate(competence, account.dueDay))}`}</p>
                      </div>
                      <Money cents={s.totalCents} size="sm" />
                    </div>
                    <Progress percent={s.percent} label={`Pagamento de ${account.name}`} />
                    <PaidRemaining paid={s.paidCents} remaining={s.remainingCents} />
                  </Link>
                ))}
              </div>
            ) : (
              <Empty title="Nenhuma despesa neste mês">Crie um lançamento para começar.</Empty>
            )}
          </section>
          <div className="col-span-5 flex flex-col gap-6">
            <MonthsChart data={monthlySeries(transactions, addMonths(competence, -5), 6)} />
            <section className="card flex flex-col gap-3 p-5">
              <div className="flex items-baseline justify-between">
                <h2>Vencimentos do mês</h2>
                <span className="text-xs text-muted">{due.length} {due.length === 1 ? 'pendente' : 'pendentes'}</span>
              </div>
              {due.length === 0 && <p className="text-muted">Tudo pago neste mês.</p>}
              <ul className="divide-y divide-outline-variant">
                {due.map(({ account, remainingCents, paidCents }) => (
                  <li key={account.id} className="flex items-center justify-between gap-3 py-3">
                    <span className="flex size-11 shrink-0 items-center justify-center rounded-2xl bg-background text-xs font-semibold">{account.dueDay ? dayMonth(dueDate(competence, account.dueDay)) : '—'}</span>
                    <div className="min-w-0 flex-1">
                      <p className="truncate font-bold">{account.name}</p>
                      <p className="text-xs text-muted">{paidCents > 0 ? 'Pago em parte' : 'Em aberto'}</p>
                    </div>
                    <Money cents={remainingCents} size="sm" className="text-remaining-text" />
                  </li>
                ))}
              </ul>
            </section>
          </div>
        </div>
      </main>
    </>
  )
}
