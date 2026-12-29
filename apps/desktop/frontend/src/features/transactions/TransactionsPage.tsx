import { CircleCheck, Plus, Search, Share, Trash2, Upload } from 'lucide-react'
import { useState } from 'react'
import { FilesService } from '../../../bindings/helpix/apps/desktop/services'
import { fromCsv, toCsv } from '../../data/csv'
import { monthShortYear } from '../../domain/competence'
import { formatBRL } from '../../domain/money'
import { errorMessage, notify, openComposer, useRepo, useStore } from '../../store'
import { Empty, PageHeader, STATUS_LABEL, StatusPill } from '../../ui'
import { DeleteDialog } from './DeleteDialog'
import { EditPanel } from './EditPanel'

export function TransactionsPage() {
  const repo = useRepo()
  const { transactions, accounts, categories, competence } = useStore()
  const [search, setSearch] = useState('')
  const [account, setAccount] = useState('all')
  const [category, setCategory] = useState('all')
  const [status, setStatus] = useState('all')
  const [selected, setSelected] = useState<Set<string>>(new Set())
  const [editingId, setEditingId] = useState<string | null>(null)
  const [deleting, setDeleting] = useState(false)

  const name = (items: { id: string; name: string }[], id: string | null) => items.find((i) => i.id === id)?.name
  const accountName = (t: (typeof transactions)[number]) => (t.type === 'income' ? 'Entradas' : (name(accounts, t.accountId) ?? '—'))
  const rows = transactions
    .filter(
      (t) =>
        t.competence === competence &&
        t.description.toLowerCase().includes(search.trim().toLowerCase()) &&
        (account === 'all' || (account === 'income' ? t.type === 'income' : t.accountId === account)) &&
        (category === 'all' || (t.categoryId ?? '') === category) &&
        (status === 'all' || t.status === status),
    )
    .sort((a, b) => accountName(a).localeCompare(accountName(b)) || a.description.localeCompare(b.description))
  // Ações em massa nunca atingem linhas escondidas pelo filtro ou por outro mês.
  const chosen = rows.filter((t) => selected.has(t.id)).map((t) => t.id)
  const editing = transactions.find((t) => t.id === editingId)

  const toggle = (id: string) => {
    setSelected((s) => {
      const next = new Set(s)
      if (!next.delete(id)) next.add(id)
      return next
    })
  }
  const clear = () => {
    setSelected(new Set())
    setDeleting(false)
  }

  const exportCsv = async () => {
    try {
      const path = await FilesService.SaveText(`helpix-${competence}.csv`, toCsv(rows, accounts, categories))
      if (path) notify(`Exportado para ${path}`)
    } catch (e) {
      notify(errorMessage(e))
    }
  }
  const importCsv = async () => {
    try {
      const text = await FilesService.OpenCSV()
      if (!text) return
      const { rows: parsed, errors } = fromCsv(text, accounts, categories)
      if (errors.length) return notify(`Nada foi importado. ${errors.slice(0, 3).join('. ')}${errors.length > 3 ? ` e mais ${errors.length - 3}` : ''}.`)
      repo.importRows(parsed)
      notify(`${parsed.length} lançamentos importados.`)
    } catch (e) {
      notify(errorMessage(e))
    }
  }

  return (
    <>
      <PageHeader title="Lançamentos" subtitle="Entradas, despesas e parcelas">
        <button type="button" className="btn-plain" onClick={importCsv}><Upload size={16} />Importar CSV</button>
        <button type="button" className="btn-plain" disabled={!rows.length} onClick={exportCsv}><Share size={16} />Exportar</button>
        <button type="button" className="btn-primary" onClick={openComposer}><Plus size={18} />Novo</button>
      </PageHeader>
      <div className="flex flex-wrap items-center gap-2 px-6 pb-3">
        <div className="relative">
          <Search size={16} aria-hidden className="absolute top-1/2 left-3 -translate-y-1/2 text-faint" />
          <input type="search" aria-label="Buscar descrição" placeholder="Buscar descrição" className="filter w-56 pl-9" value={search} onChange={(e) => setSearch(e.target.value)} />
        </div>
        <select aria-label="Filtrar por conta" className="filter" value={account} onChange={(e) => setAccount(e.target.value)}>
          <option value="all">Todas as contas</option>
          <option value="income">Entradas</option>
          {accounts.map((a) => <option key={a.id} value={a.id}>{a.name}</option>)}
        </select>
        <select aria-label="Filtrar por categoria" className="filter" value={category} onChange={(e) => setCategory(e.target.value)}>
          <option value="all">Todas as categorias</option>
          <option value="">Sem categoria</option>
          {categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
        </select>
        <select aria-label="Filtrar por status" className="filter" value={status} onChange={(e) => setStatus(e.target.value)}>
          <option value="all">Todos os status</option>
          {Object.entries(STATUS_LABEL).map(([v, l]) => <option key={v} value={v}>{l}</option>)}
        </select>
        <span className="ml-auto text-xs font-semibold text-muted">{rows.length} {rows.length === 1 ? 'registro' : 'registros'}</span>
      </div>
      {chosen.length > 0 && (
        <div className="mx-6 mb-3 flex items-center justify-between rounded-card bg-ink px-4 py-2 text-white">
          <span className="text-xs font-semibold">{chosen.length} {chosen.length === 1 ? 'selecionado' : 'selecionados'}</span>
          <div className="flex items-center gap-2">
            <select aria-label="Categorizar selecionados" className="rounded-full bg-white px-3 py-1.5 text-xs text-ink" value="" onChange={(e) => { repo.updateMany(chosen, { categoryId: e.target.value === '-' ? null : e.target.value }); clear() }}>
              <option value="" disabled>Categorizar…</option>
              <option value="-">Sem categoria</option>
              {categories.map((c) => <option key={c.id} value={c.id}>{c.name}</option>)}
            </select>
            <button type="button" className="btn-primary py-1.5 text-xs" onClick={() => { repo.setPaid(chosen, true); clear() }}><CircleCheck size={16} />Marcar como pago</button>
            <button type="button" className="btn-danger py-1.5 text-xs" onClick={() => setDeleting(true)}><Trash2 size={16} />Excluir</button>
          </div>
        </div>
      )}
      {deleting && <DeleteDialog items={rows.filter((t) => selected.has(t.id))} onClose={() => setDeleting(false)} onDeleted={clear} />}
      <main className="flex items-start gap-3 px-6 pb-6">
        {rows.length === 0 ? <div className="flex-1"><Empty title="Nenhum lançamento encontrado">Ajuste os filtros ou escolha outro mês.</Empty></div> : (
          <div className="card min-w-0 flex-1 overflow-x-auto">
            <table className="w-full text-left text-xs">
              <thead className="border-b border-outline-variant bg-background/60 text-muted uppercase">
                <tr>
                  <th className="w-8 py-2 pl-4"><input type="checkbox" aria-label="Selecionar todos" className="accent-ink" checked={chosen.length === rows.length} onChange={() => (chosen.length === rows.length ? clear() : setSelected(new Set(rows.map((t) => t.id))))} /></th>
                  {['Comp.', 'Descrição', 'Categoria', 'Conta', 'Parc.'].map((h) => <th key={h} className="p-2 font-semibold">{h}</th>)}
                  <th className="p-2 text-right font-semibold">Valor</th>
                  <th className="p-2 pr-4 text-right font-semibold">Status</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-outline-variant">
                {rows.map((t) => (
                  <tr key={t.id} onClick={() => setEditingId(t.id)} className={`cursor-pointer hover:bg-background/60 ${t.id === editingId ? 'bg-background' : selected.has(t.id) ? 'bg-primary-container/40' : ''}`}>
                    <td className="py-3 pl-4" onClick={(e) => e.stopPropagation()}><input type="checkbox" aria-label={`Selecionar ${t.description}`} className="accent-ink" checked={selected.has(t.id)} onChange={() => toggle(t.id)} /></td>
                    <td className="p-2 text-muted">{monthShortYear(t.competence)}</td>
                    <td className="p-2"><button type="button" className="text-left text-sm font-bold">{t.description}</button></td>
                    <td className="p-2 text-muted">{name(categories, t.categoryId) ?? '—'}</td>
                    <td className="p-2">{accountName(t)}</td>
                    <td className="p-2 text-muted">{t.installmentTotal ? `${t.installmentNumber}/${t.installmentTotal}` : t.recurrenceId || t.legacyKind === 'fixed' ? 'Fixo' : '—'}</td>
                    <td className={`p-2 text-right text-sm font-bold whitespace-nowrap ${t.type === 'income' ? 'text-primary-text' : ''}`}>{formatBRL(t.amountCents)}</td>
                    <td className="p-2 pr-4 text-right"><StatusPill status={t.status} /></td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        )}
        {editing && <EditPanel key={editing.id} tx={editing} onClose={() => setEditingId(null)} />}
      </main>
    </>
  )
}
