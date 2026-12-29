import { X } from 'lucide-react'
import { useEffect, useRef, useState, type FormEvent } from 'react'
import { currentCompetence } from '../../domain/competence'
import { buildEntries, type EntryDraft } from '../../domain/entries'
import { formatBRL, parseBRL } from '../../domain/money'
import { splitInstallments } from '../../domain/series'
import { closeComposer, useRepo, useStore } from '../../store'
import { Field, MonthPicker, Segmented } from '../../ui'

function today() {
  const d = new Date()
  return `${currentCompetence(d)}-${String(d.getDate()).padStart(2, '0')}`
}

export function Composer() {
  const repo = useRepo()
  const { accounts, categories, competence, transactions } = useStore()
  const dialog = useRef<HTMLDialogElement>(null)
  const [amount, setAmount] = useState('')
  const [error, setError] = useState('')
  const [draft, setDraft] = useState<Omit<EntryDraft, 'amountCents'>>({
    description: '', type: 'expense', competence, date: today(), accountId: accounts[0]?.id ?? null, categoryId: null, paid: false, frequency: 'once', installments: 3,
  })
  const patch = (p: Partial<typeof draft>) => setDraft((d) => ({ ...d, ...p }))
  const cents = parseBRL(amount)
  useEffect(() => dialog.current?.showModal(), [])

  const submit = (e: FormEvent) => {
    e.preventDefault()
    const description = draft.description.trim()
    if (cents === null) return setError('Informe o valor no formato 1.234,56.')
    if (!description) return setError('Informe a descrição.')
    if (draft.type === 'expense' && !draft.accountId) return setError('Escolha uma conta. Você pode criar contas em Configurações.')
    const accountId = draft.type === 'income' ? null : draft.accountId
    repo.create(buildEntries({ ...draft, description, accountId, amountCents: cents }, repo.newId(), new Date().toISOString()))
    closeComposer()
  }

  return (
    <dialog ref={dialog} onClose={closeComposer} aria-labelledby="composer-title" className="m-auto w-[30rem] rounded-3xl bg-surface p-6 backdrop:bg-ink/40">
      <form onSubmit={submit} className="flex flex-col gap-4">
        <div className="flex items-center justify-between">
          <h2 id="composer-title">Novo lançamento</h2>
          <button type="button" aria-label="Fechar" className="rounded-full bg-background p-2" onClick={closeComposer}><X size={18} /></button>
        </div>
        <Segmented label="Tipo" value={draft.type} options={[['expense', 'Despesa'], ['income', 'Entrada']]} onChange={(type) => patch({ type })} />
        <label className="flex flex-col items-center gap-1">
          <span className="text-xs font-semibold text-muted">{draft.frequency === 'installments' ? 'Valor total' : 'Valor'}</span>
          <input autoFocus inputMode="decimal" placeholder="0,00" value={amount} onChange={(e) => setAmount(e.target.value)} className="w-64 border-b border-outline-variant bg-transparent text-center font-display text-[42px] outline-none focus:border-ink" />
        </label>
        <Field label="Descrição">
          <input className="field" list="descriptions" maxLength={200} value={draft.description} onChange={(e) => patch({ description: e.target.value })} />
        </Field>
        <datalist id="descriptions">{[...new Set(transactions.map((t) => t.description))].map((d) => <option key={d} value={d} />)}</datalist>
        {draft.type === 'expense' && (
          <div role="group" aria-label="Conta ou banco" className="flex flex-wrap gap-1.5">
            {accounts.map((a) => <button key={a.id} type="button" aria-pressed={a.id === draft.accountId} className={a.id === draft.accountId ? 'chip-on' : 'chip'} onClick={() => patch({ accountId: a.id })}>{a.name}</button>)}
          </div>
        )}
        <div className="flex items-end justify-between gap-3">
          <div className="flex-1">
            <Field label="Categoria">
              <select className="field" value={draft.categoryId ?? ''} onChange={(e) => patch({ categoryId: e.target.value || null })}>
                <option value="">Sem categoria</option>
                {categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
              </select>
            </Field>
          </div>
          <MonthPicker value={draft.competence} onChange={(c) => patch({ competence: c })} />
        </div>
        <Segmented label="Frequência" value={draft.frequency} options={[['once', 'Único'], ['fixed', 'Fixo'], ['installments', 'Parcelado']]} onChange={(frequency) => patch({ frequency })} />
        {draft.frequency === 'fixed' && <p className="text-xs text-muted">Cria os próximos 24 meses.</p>}
        {draft.frequency === 'installments' && (
          <div className="flex items-center justify-between rounded-2xl bg-background p-3">
            <label className="flex items-center gap-2">Parcelas
              <input type="number" min={2} max={120} className="field w-20 bg-surface" value={draft.installments} onChange={(e) => patch({ installments: Math.min(120, Math.max(2, Math.trunc(Number(e.target.value)) || 2)) })} />
            </label>
            {cents !== null && <span className="font-bold text-primary-text">{draft.installments}x de {formatBRL(splitInstallments(cents, draft.installments)[0])}</span>}
          </div>
        )}
        <label className="flex items-center justify-between font-bold">
          {draft.frequency === 'once' ? 'Já está pago' : 'O primeiro já está pago'}
          <input type="checkbox" className="size-5 accent-primary" checked={draft.paid} onChange={(e) => patch({ paid: e.target.checked })} />
        </label>
        {error && <p role="alert" className="text-remaining-text">{error}</p>}
        <button type="submit" className="btn-primary">Salvar</button>
      </form>
    </dialog>
  )
}
