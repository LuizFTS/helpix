import { Link, Outlet } from '@tanstack/react-router'
import { CloudOff, CreditCard, House, PieChart, ReceiptText, Settings, X } from 'lucide-react'
import { useEffect, useSyncExternalStore } from 'react'
import { Composer } from './features/transactions/Composer'
import { notify, useStore } from './store'
import { TitleBar } from './TitleBar'

const NAV = [
  ['/', 'Início', House],
  ['/lancamentos', 'Lançamentos', ReceiptText],
  ['/cartoes', 'Cartões', CreditCard],
  ['/visao-geral', 'Visão geral', PieChart],
  ['/configuracoes', 'Configurações', Settings],
] as const

const subscribe = (cb: () => void) => {
  window.addEventListener('online', cb)
  window.addEventListener('offline', cb)
  return () => {
    window.removeEventListener('online', cb)
    window.removeEventListener('offline', cb)
  }
}

export function Shell() {
  const { user, ready, composerOpen, notice } = useStore()
  const online = useSyncExternalStore(subscribe, () => navigator.onLine)
  useEffect(() => {
    if (!notice) return
    const timer = setTimeout(() => notify(null), 8000)
    return () => clearTimeout(timer)
  }, [notice])

  return (
    <div className="flex h-screen flex-col">
      <TitleBar sidebar />
      <div className="flex min-h-0 flex-1">
      <aside className="flex w-60 shrink-0 flex-col justify-between bg-ink p-5 text-white">
          <nav aria-label="Navegação principal" className="flex flex-col gap-1">
            {NAV.map(([to, label, Icon]) => (
              <Link key={to} to={to} className="flex items-center gap-3 rounded-2xl p-3 text-label font-bold focus-visible:outline-primary" activeProps={{ className: 'bg-white/10 text-white' }} inactiveProps={{ className: 'text-on-ink-muted hover:bg-white/5 hover:text-white' }}>
                <Icon size={20} aria-hidden />{label}
              </Link>
            ))}
          </nav>
        <div className="rounded-2xl bg-white/5 p-3">
          <p className="truncate text-sm font-bold">{user?.name}</p>
          <p className="truncate text-xs text-on-ink-muted">{user?.email}</p>
        </div>
      </aside>
      <div className="min-w-0 flex-1 overflow-y-auto">
        {!online && (
          <p role="status" className="mx-6 mt-4 flex items-center gap-2 rounded-card bg-remaining-container px-4 py-3 text-on-remaining-container">
            <CloudOff size={18} aria-hidden /> Sem conexão. Suas alterações ficam salvas aqui e sincronizam depois.
          </p>
        )}
        {ready ? <Outlet /> : <p className="p-6 text-muted">Carregando…</p>}
      </div>
      </div>
      {composerOpen && <Composer />}
      {notice && (
        <div role="alert" className="fixed right-6 bottom-6 z-50 flex max-w-md items-center gap-3 rounded-card bg-ink px-4 py-3 text-white">
          {notice}
          <button type="button" aria-label="Fechar aviso" onClick={() => notify(null)}><X size={16} /></button>
        </div>
      )}
    </div>
  )
}
