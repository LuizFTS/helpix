import { Trash2, X } from 'lucide-react'
import { useState, type FormEvent } from 'react'
import type { Scope, TxPatch } from '../../data/repository'
import { formatBRL, parseBRL } from '../../domain/money'
import type { Transaction, TxStatus } from '../../domain/types'
import { errorMessage, useRepo, useStore } from '../../store'
import { Field, MonthPicker, STATUS_LABEL } from '../../ui'
import { DeleteDialog } from './DeleteDialog'

export function EditPanel({ tx, onClose }: { tx: Transaction; onClose: () => void }) {
  const repo = useRepo()
  const { accounts, categories } = useStore()
  const [form, setForm] = useState({ ...tx, amount: formatBRL(tx.amountCents).replace('R$ ', '') })
  const [scope, setScope] = useState<Scope>('one')
  const [deleting, setDeleting] = useState(false)
  const [error, setError] = useState('')
  const patch = (p: Partial<typeof form>) => setForm((f) => ({ ...f, ...p }))
  const inSeries = Boolean(tx.planId || tx.recurrenceId)

  const run = async (action: () => Promise<void>) => {
    try {
      await action()
      onClose()
    } catch (e) {
      setError(errorMessage(e))
    }
  }
  const submit = (e: FormEvent) => {
    e.preventDefault()
    const amountCents = parseBRL(form.amount)
    const description = form.description.trim()
    if (amountCents === null) return setError('Informe o valor no formato 1.234,56.')
    if (!description) return setError('Informe a descrição.')
    // Só o que mudou, para não desfazer uma edição feita no celular ao mesmo tempo.
    const next: TxPatch = { description, amountCents, categoryId: form.categoryId, accountId: form.accountId, status: form.status, competence: form.competence }
    const changed = Object.fromEntries(Object.entries(next).filter(([k, v]) => v !== tx[k as keyof Transaction])) as TxPatch
    if (changed.status) changed.paidAt = changed.status === 'paid' ? new Date().toISOString() : null
    if (!Object.keys(changed).length) return onClose()
    void run(() => repo.update(tx, changed, scope))
  }

  return (
    <aside aria-label="Editar lançamento" className="card w-72 shrink-0 p-4">
      <form onSubmit={submit} className="flex flex-col gap-3">
        <div className="flex items-center justify-between">
          <h2>Editar lançamento</h2>
          <button type="button" aria-label="Fechar painel" className="rounded-full bg-background p-2" onClick={onClose}><X size={16} /></button>
        </div>
        <Field label="Descrição"><input className="field" maxLength={200} value={form.description} onChange={(e) => patch({ description: e.target.value })} /></Field>
        <Field label="Valor (R$)"><input className="field" inputMode="decimal" value={form.amount} onChange={(e) => patch({ amount: e.target.value })} /></Field>
        <Field label="Categoria">
          <select className="field" value={form.categoryId ?? ''} onChange={(e) => patch({ categoryId: e.target.value || null })}>
            <option value="">Sem categoria</option>
            {categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
          </select>
        </Field>
        {tx.type === 'expense' && (
          <Field label="Conta">
            <select className="field" value={form.accountId ?? ''} onChange={(e) => patch({ accountId: e.target.value })}>
              {accounts.map((a) => <option key={a.id} value={a.id}>{a.name}</option>)}
            </select>
          </Field>
        )}
        <Field label="Status">
          <select className="field" value={form.status} onChange={(e) => patch({ status: e.target.value as TxStatus })}>
            {Object.entries(STATUS_LABEL).map(([v, l]) => <option key={v} value={v}>{l}</option>)}
          </select>
        </Field>
        <MonthPicker value={form.competence} onChange={(competence) => patch({ competence })} />
        {inSeries && (
          <Field label="Aplicar alterações a">
            <select className="field" value={scope} onChange={(e) => setScope(e.target.value as Scope)}>
              <option value="one">Só este</option>
              <option value="following">Este e os próximos</option>
            </select>
          </Field>
        )}
        {error && <p role="alert" className="text-xs text-remaining-text">{error}</p>}
        <button type="submit" className="btn-primary">Salvar alterações</button>
        <button type="button" className="btn-danger" onClick={() => setDeleting(true)}><Trash2 size={16} />Excluir</button>
      </form>
      {deleting && <DeleteDialog items={[tx]} onClose={() => setDeleting(false)} onDeleted={onClose} />}
    </aside>
  )
}
