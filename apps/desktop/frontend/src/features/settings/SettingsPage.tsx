import { signOut } from 'firebase/auth'
import { Download, LogOut, Plus, Trash2 } from 'lucide-react'
import { useState, type FormEvent } from 'react'
import { FilesService } from '../../../bindings/helpix/apps/desktop/services'
import { auth } from '../../data/firebase'
import type { AccountKind } from '../../domain/types'
import { errorMessage, notify, useRepo, useStore } from '../../store'
import { KIND_LABEL, PageHeader } from '../../ui'

export function SettingsPage() {
  const repo = useRepo()
  const { accounts, categories, user } = useStore()
  const [busy, setBusy] = useState(false)

  const add = (list: { name: string }[], save: (name: string) => void) => (e: FormEvent<HTMLFormElement>) => {
    e.preventDefault()
    const form = e.currentTarget
    const name = String(new FormData(form).get('name')).trim()
    if (!name) return
    if (list.some((i) => i.name.toLowerCase() === name.toLowerCase())) return notify(`"${name}" já existe.`)
    save(name)
    form.reset()
  }
  const remove = async (kind: 'accounts' | 'categories', id: string, name: string) => {
    try {
      if (await repo.isUsed(kind === 'accounts' ? 'accountId' : 'categoryId', id)) return notify(`"${name}" tem lançamentos e não pode ser excluída.`)
      repo.remove(kind, id)
    } catch {
      notify('Conecte-se à internet para excluir.')
    }
  }
  const backup = async () => {
    setBusy(true)
    try {
      const data = await repo.exportAll()
      const path = await FilesService.SaveText(`helpix-backup-${data.exportedAt.slice(0, 10)}.json`, JSON.stringify(data, null, 2))
      if (path) notify(`Backup salvo em ${path}`)
    } catch (e) {
      notify(`O backup não foi feito: ${errorMessage(e)}`)
    } finally {
      setBusy(false)
    }
  }

  return (
    <>
      <PageHeader title="Configurações" subtitle="Contas, categorias e backup" month={false} />
      <main className="grid grid-cols-2 items-start gap-6 px-6 pb-6">
        <section className="card flex flex-col gap-3 p-5">
          <h2>Contas e bancos</h2>
          <ul className="flex flex-col gap-2">
            {accounts.map((a) => (
              <li key={a.id} className="flex items-center gap-2">
                <span className="min-w-0 flex-1 truncate font-bold">{a.name}</span>
                <select aria-label={`Tipo de ${a.name}`} className="filter" value={a.kind} onChange={(e) => repo.saveAccount({ ...a, kind: e.target.value as AccountKind })}>
                  {Object.entries(KIND_LABEL).map(([v, l]) => <option key={v} value={v}>{l}</option>)}
                </select>
                <select aria-label={`Vencimento de ${a.name}`} className="filter" value={a.dueDay ?? ''} onChange={(e) => repo.saveAccount({ ...a, dueDay: Number(e.target.value) || null })}>
                  <option value="">Sem vencimento</option>
                  {Array.from({ length: 31 }, (_, i) => <option key={i} value={i + 1}>Dia {i + 1}</option>)}
                </select>
                <button type="button" aria-label={`Excluir ${a.name}`} className="p-2 text-muted hover:text-remaining-text" onClick={() => remove('accounts', a.id, a.name)}><Trash2 size={16} /></button>
              </li>
            ))}
          </ul>
          <form className="flex gap-2" onSubmit={add(accounts, (name) => repo.saveAccount({ id: repo.newId(), name, kind: 'card', color: null, dueDay: null }))}>
            <input name="name" aria-label="Nova conta" placeholder="Nova conta" maxLength={60} className="field" />
            <button type="submit" aria-label="Adicionar conta" className="btn-primary"><Plus size={16} /></button>
          </form>
        </section>
        <div className="flex flex-col gap-6">
          <section className="card flex flex-col gap-3 p-5">
            <h2>Categorias</h2>
            <ul className="flex flex-wrap gap-2">
              {categories.map((c) => (
                <li key={c.id} className="chip flex items-center gap-2">{c.name}
                  <button type="button" aria-label={`Excluir ${c.name}`} className="hover:text-remaining-text" onClick={() => remove('categories', c.id, c.name)}><Trash2 size={13} /></button>
                </li>
              ))}
            </ul>
            <form className="flex gap-2" onSubmit={add(categories, (name) => repo.saveCategory({ id: repo.newId(), name, icon: null, color: null }))}>
              <input name="name" aria-label="Nova categoria" placeholder="Nova categoria" maxLength={60} className="field" />
              <button type="submit" aria-label="Adicionar categoria" className="btn-primary"><Plus size={16} /></button>
            </form>
          </section>
          <section className="card flex flex-col items-start gap-3 p-5">
            <h2>Dados e conta</h2>
            <p className="text-muted">Conectado como {user?.email}</p>
            <div className="flex gap-2">
              <button type="button" className="btn-primary" disabled={busy} onClick={backup}><Download size={16} />{busy ? 'Preparando…' : 'Fazer backup (JSON)'}</button>
              <button type="button" className="btn-plain" onClick={() => void signOut(auth)}><LogOut size={16} />Sair</button>
            </div>
          </section>
        </div>
      </main>
    </>
  )
}
