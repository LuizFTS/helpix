import { create } from 'zustand'
import type { Repository } from './data/repository'
import { currentCompetence } from './domain/competence'
import type { Account, Category, Transaction } from './domain/types'

interface State {
  repo: Repository | null
  user: { name: string; email: string } | null
  competence: string
  transactions: Transaction[]
  accounts: Account[]
  categories: Category[]
  ready: boolean
  composerOpen: boolean
  notice: string | null
}

export const useStore = create<State>(() => ({
  repo: null,
  user: null,
  competence: currentCompetence(),
  transactions: [],
  accounts: [],
  categories: [],
  ready: false,
  composerOpen: false,
  notice: null,
}))

const set = useStore.setState
export const setCompetence = (competence: string) => set({ competence })
export const openComposer = () => set({ composerOpen: true })
export const closeComposer = () => set({ composerOpen: false })
export const notify = (notice: string | null) => set({ notice })

export function useRepo(): Repository {
  const repo = useStore((s) => s.repo)
  if (!repo) throw new Error('useRepo fora da área autenticada')
  return repo
}
export const errorMessage = (e: unknown) => (e instanceof Error ? e.message : String(e))
