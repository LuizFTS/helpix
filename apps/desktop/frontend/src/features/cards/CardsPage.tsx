import { useNavigate, useSearch } from '@tanstack/react-router'
import { Check, CircleCheck, Search } from 'lucide-react'
import { useState } from 'react'
import { dayMonth, dueDate } from '../../domain/competence'
import { accountSummaries } from '../../domain/summary'
import { useRepo, useStore } from '../../store'
import { Empty, KIND_LABEL, Money, PageHeader, PaidRemaining, Progress, STATUS_LABEL } from '../../ui'

const FILTERS = [['all', 'Todos'], ['open', 'Pendentes'], ['paid', 'Pagos'], ['installments', 'Parcelados']] as const

export function CardsPage() {
  const repo = useRepo()
  const navigate = useNavigate()
  const { conta } = useSearch({ from: '/cartoes' })
  const { transactions, accounts, categories, competence } = useStore()
  const [filter, setFilter] = useState<(typeof FILTERS)[number][0]>('all')
  const [search, setSearch] = useState('')

  const summaries = accountSummaries(transactions, accounts, competence)
  const summary = summaries.find((s) => s.accountId === conta) ?? summaries[0]
  const account = accounts.find((a) => a.id === summary?.accountId)
  const items = transactions
    .filter((t) => t.competence === competence && t.type === 'expense' && t.accountId === account?.id)
    .sort((a, b) => a.description.localeCompare(b.description))
  const categoryName = (id: string | null) => categories.find((c) => c.id === id)?.name ?? 'Sem categoria'
  const term = search.trim().toLowerCase()
  const visible = items.filter(
    (t) =>
      (filter === 'all' || (filter === 'open' && t.status !== 'paid') || (filter === 'paid' && t.status === 'paid') || (filter === 'installments' && t.installmentTotal)) &&
      `${t.description} ${categoryName(t.categoryId)}`.toLowerCase().includes(term),
  )
  const open = items.filter((t) => t.status !== 'paid')

  return (
    <>
      <PageHeader title="Cartões" subtitle="Faturas, contas e empréstimos do mês" />
      <main className="flex items-start gap-6 px-6 pb-6">
        {!summary || !account ? (
          <div className="flex-1"><Empty title="Nenhuma despesa neste mês">Escolha outro mês ou crie um lançamento.</Empty></div>
        ) : (
          <>
            <nav aria-label="Contas" className="flex w-64 shrink-0 flex-col gap-3">
              {summaries.map((s) => {
                const a = accounts.find((x) => x.id === s.accountId)!
                const active = a.id === account.id
                return (
                  <button key={a.id} type="button" aria-pressed={active} onClick={() => navigate({ to: '/cartoes', search: { conta: a.id } })} className={`card flex items-center justify-between gap-2 p-4 text-left ${active ? 'ring-2 ring-ink' : ''}`}>
                    <span className="truncate font-bold">{a.name}</span>
                    <Money cents={s.totalCents} size="sm" />
                  </button>
                )
              })}
            </nav>
            <div className="flex min-w-0 flex-1 flex-col gap-4">
              <section className="card flex flex-col gap-4 p-5">
                <div className="flex items-start justify-between">
                  <div>
                    <h2>{account.name}</h2>
                    <p className="text-xs text-muted">{KIND_LABEL[account.kind]}{account.dueDay && ` · Vence ${dayMonth(dueDate(competence, account.dueDay))}`}</p>
                  </div>
                  <Money cents={summary.totalCents} />
                </div>
                <Progress percent={summary.percent} label={`Pagamento de ${account.name}`} />
                <PaidRemaining paid={summary.paidCents} remaining={summary.remainingCents} />
                <button type="button" className="btn-primary" disabled={!open.length} onClick={() => repo.setPaid(open.map((t) => t.id), true)}>
                  <CircleCheck size={18} />{open.length ? `Marcar tudo como pago (${open.length})` : 'Tudo pago'}
                </button>
              </section>
              <div className="flex flex-wrap items-center gap-2">
                <div className="relative min-w-56 flex-1">
                  <Search size={16} aria-hidden className="absolute top-1/2 left-3 -translate-y-1/2 text-faint" />
                  <input type="search" aria-label="Buscar lançamento ou categoria" placeholder="Buscar lançamento ou categoria" className="filter w-full pl-9" value={search} onChange={(e) => setSearch(e.target.value)} />
                </div>
                {FILTERS.map(([v, label]) => <button key={v} type="button" aria-pressed={filter === v} className={filter === v ? 'chip-on' : 'chip'} onClick={() => setFilter(v)}>{label}</button>)}
              </div>
              {visible.length === 0 ? <Empty title="Nenhum lançamento encontrado">Ajuste a busca ou os filtros.</Empty> : (
                <ul className="flex flex-col gap-2">
                  {visible.map((t) => {
                    const paid = t.status === 'paid'
                    return (
                      <li key={t.id} className="card flex items-center gap-3 p-4">
                        <button type="button" role="checkbox" aria-checked={paid} aria-label={`${t.description} pago`} onClick={() => repo.setPaid([t.id], !paid)} className={`flex size-6 shrink-0 items-center justify-center rounded-full ${paid ? 'bg-primary text-on-primary' : 'border-2 border-outline'}`}>{paid && <Check size={14} />}</button>
                        <div className="min-w-0 flex-1">
                          <p className="truncate font-bold">{t.description}</p>
                          <p className="text-xs text-muted">{categoryName(t.categoryId)}{t.installmentTotal && ` · ${t.installmentNumber}/${t.installmentTotal}`} · {STATUS_LABEL[t.status]}</p>
                        </div>
                        <Money cents={t.amountCents} size="sm" className={paid ? '' : 'text-remaining-text'} />
                      </li>
                    )
                  })}
                </ul>
              )}
            </div>
          </>
        )}
      </main>
    </>
  )
}
