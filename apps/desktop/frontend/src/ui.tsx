import { ChevronLeft, ChevronRight } from 'lucide-react'
import type { ReactNode } from 'react'
import { addMonths, monthLong } from './domain/competence'
import { formatBRL } from './domain/money'
import type { AccountKind, TxStatus } from './domain/types'
import { setCompetence, useStore } from './store'

export const KIND_LABEL: Record<AccountKind, string> = { card: 'Cartão', bank: 'Conta', pix: 'Pix', loan: 'Empréstimo' }
export const STATUS_LABEL: Record<TxStatus, string> = { paid: 'Pago', pending: 'Pendente', planned: 'Previsto' }

/** Valor em destaque: símbolo discreto e centavos menores. */
export function Money({ cents, size = 'md', className = '' }: { cents: number; size?: 'md' | 'sm'; className?: string }) {
  const [whole, decimals] = formatBRL(Math.abs(cents)).replace('R$ ', '').split(',')
  return (
    <span className={`shrink-0 font-display whitespace-nowrap ${size === 'md' ? 'text-display-md leading-none' : 'text-display-sm'} ${className}`}>
      <span className="mr-1 font-sans text-xs opacity-70">{cents < 0 ? '-R$' : 'R$'}</span>
      {whole}
      <span className={size === 'md' ? 'text-display-sm opacity-70' : ''}>,{decimals}</span>
    </span>
  )
}

export function Progress({ percent, label }: { percent: number; label: string }) {
  return (
    <div className="h-2 w-full overflow-hidden rounded-full bg-track" role="progressbar" aria-valuenow={percent} aria-valuemin={0} aria-valuemax={100} aria-label={label}>
      <div className="h-full rounded-full bg-primary transition-[width] duration-400" style={{ width: `${percent}%` }} />
    </div>
  )
}

export function PaidRemaining({ paid, remaining }: { paid: number; remaining: number }) {
  return (
    <div className="flex justify-between gap-2 text-xs">
      <span className="text-primary-text">Pago: {formatBRL(paid)}</span>
      <span className={remaining > 0 ? 'text-remaining-text' : 'text-muted'}>Restante: {formatBRL(remaining)}</span>
    </div>
  )
}

export function StatusPill({ status }: { status: TxStatus }) {
  const tone = { paid: 'bg-primary-container text-on-primary-container', pending: 'bg-remaining-container text-on-remaining-container', planned: 'bg-subtle text-on-subtle' }[status]
  return <span className={`rounded-full px-2 py-1 text-xs font-semibold ${tone}`}>{STATUS_LABEL[status]}</span>
}

export function MonthPicker({ value, onChange }: { value: string; onChange: (c: string) => void }) {
  const arrow = 'inline-flex size-8 items-center justify-center rounded-full text-muted hover:bg-subtle'
  return (
    <div role="group" aria-label="Selecionar mês" className="inline-flex items-center gap-1 rounded-full bg-surface px-2 py-1 shadow-card">
      <button type="button" aria-label="Mês anterior" className={arrow} onClick={() => onChange(addMonths(value, -1))}><ChevronLeft size={16} /></button>
      <span aria-live="polite" className="min-w-32 text-center text-xs font-semibold tracking-wider uppercase">{monthLong(value)}</span>
      <button type="button" aria-label="Próximo mês" className={arrow} onClick={() => onChange(addMonths(value, 1))}><ChevronRight size={16} /></button>
    </div>
  )
}

export function PageHeader({ title, subtitle, children, month = true }: { title: string; subtitle: string; children?: ReactNode; month?: boolean }) {
  const competence = useStore((s) => s.competence)
  return (
    <header className="flex flex-wrap items-center justify-between gap-4 px-6 pt-5 pb-4">
      <div>
        <h1>{title}</h1>
        <p className="mt-1 text-xs text-muted">{subtitle}</p>
      </div>
      <div className="flex items-center gap-3">
        {month && <MonthPicker value={competence} onChange={setCompetence} />}
        {children}
      </div>
    </header>
  )
}

export function Empty({ title, children }: { title: string; children?: ReactNode }) {
  return (
    <div className="card flex flex-col items-center gap-2 p-8 text-center">
      <p className="text-base font-bold">{title}</p>
      <div className="text-xs text-muted">{children}</div>
    </div>
  )
}

export function Segmented<T extends string>({ label, value, options, onChange }: { label: string; value: T; options: [T, string][]; onChange: (v: T) => void }) {
  return (
    <div role="group" aria-label={label} className="flex gap-1 rounded-full bg-background p-1">
      {options.map(([v, text]) => (
        <button key={v} type="button" aria-pressed={v === value} onClick={() => onChange(v)} className={`flex-1 rounded-full py-2 text-label font-bold ${v === value ? 'bg-ink text-white' : 'text-muted hover:text-ink'}`}>{text}</button>
      ))}
    </div>
  )
}

export function Field({ label, children }: { label: string; children: ReactNode }) {
  return (
    <label className="flex flex-col gap-1">
      <span className="text-xs font-semibold text-muted">{label}</span>
      {children}
    </label>
  )
}
