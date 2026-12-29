import { onAuthStateChanged } from 'firebase/auth'
import { createHashHistory, createRootRoute, createRoute, createRouter, RouterProvider } from '@tanstack/react-router'
import { useEffect, useState } from 'react'
import { signIn } from './data/auth'
import { auth, isConfigured, useEmulator } from './data/firebase'
import { Repository } from './data/repository'
import { CardsPage } from './features/cards/CardsPage'
import { DashboardPage } from './features/dashboard/DashboardPage'
import { OverviewPage } from './features/dashboard/OverviewPage'
import { SettingsPage } from './features/settings/SettingsPage'
import { TransactionsPage } from './features/transactions/TransactionsPage'
import { Shell } from './Shell'
import { errorMessage, notify, useStore } from './store'
import { TitleBar } from './TitleBar'

const rootRoute = createRootRoute({ component: Shell })
const routeTree = rootRoute.addChildren([
  createRoute({ getParentRoute: () => rootRoute, path: '/', component: DashboardPage }),
  createRoute({ getParentRoute: () => rootRoute, path: '/lancamentos', component: TransactionsPage }),
  createRoute({ getParentRoute: () => rootRoute, path: '/cartoes', component: CardsPage, validateSearch: (s: Record<string, unknown>): { conta?: string } => (typeof s.conta === 'string' ? { conta: s.conta } : {}) }),
  createRoute({ getParentRoute: () => rootRoute, path: '/visao-geral', component: OverviewPage }),
  createRoute({ getParentRoute: () => rootRoute, path: '/configuracoes', component: SettingsPage }),
])
const router = createRouter({ routeTree, history: createHashHistory() })
declare module '@tanstack/react-router' {
  interface Register { router: typeof router }
}

function Login() {
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState('')
  const submit = async () => {
    setBusy(true)
    setError('')
    try {
      await signIn()
    } catch (e) {
      setError(errorMessage(e))
    } finally {
      setBusy(false)
    }
  }
  return (
    <div className="flex h-screen flex-col">
    <TitleBar />
    <main className="flex min-h-0 flex-1 items-center justify-center p-8">
      <div className="card flex w-96 flex-col items-center gap-4 p-8 text-center">
        <span className="rounded-2xl bg-ink p-2"><img src="/helpix-simbolo.svg" alt="" className="size-10" /></span>
        <h1>Helpix</h1>
        {isConfigured ? (
          <>
            <p className="text-muted">{busy && !useEmulator ? 'Conclua o login na janela do navegador.' : 'Entre para ver suas finanças.'}</p>
            <button type="button" className="btn-primary w-full" disabled={busy} onClick={submit}>{useEmulator ? 'Entrar no emulador' : 'Entrar com Google'}</button>
          </>
        ) : (
          <p className="text-muted">O Firebase não está configurado. Preencha <code>frontend/.env.production.local</code> e compile de novo.</p>
        )}
        {error && <p role="alert" className="text-remaining-text">{error}</p>}
      </div>
    </main>
    </div>
  )
}

export default function App() {
  const { repo, competence } = useStore()
  const [checking, setChecking] = useState(true)

  useEffect(
    () =>
      onAuthStateChanged(auth, (user) => {
        setChecking(false)
        useStore.setState({
          repo: user ? new Repository(user.uid, (e) => notify(errorMessage(e))) : null,
          user: user ? { name: user.displayName ?? user.email ?? 'Você', email: user.email ?? '' } : null,
          transactions: [], accounts: [], categories: [], ready: false,
        })
      }),
    [],
  )
  useEffect(() => repo?.watchTransactions(competence, (transactions) => useStore.setState({ transactions, ready: true })), [repo, competence])
  useEffect(() => {
    if (!repo) return
    const stops = [
      repo.watchAccounts((accounts) => useStore.setState({ accounts: accounts.sort((a, b) => a.name.localeCompare(b.name)) })),
      repo.watchCategories((categories) => useStore.setState({ categories: categories.sort((a, b) => a.name.localeCompare(b.name)) })),
    ]
    return () => stops.forEach((stop) => stop())
  }, [repo])

  if (checking) return <TitleBar />
  return repo ? <RouterProvider router={router} /> : <Login />
}
