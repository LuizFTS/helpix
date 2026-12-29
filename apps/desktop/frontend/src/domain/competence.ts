const LONG = ['Janeiro', 'Fevereiro', 'Março', 'Abril', 'Maio', 'Junho', 'Julho', 'Agosto', 'Setembro', 'Outubro', 'Novembro', 'Dezembro']

const pad = (n: number) => String(n).padStart(2, '0')
const split = (c: string) => c.split('-').map(Number) as [number, number]

export function addMonths(competence: string, n: number): string {
  const [y, m] = split(competence)
  const total = y * 12 + (m - 1) + n
  return `${Math.floor(total / 12)}-${pad((total % 12) + 1)}`
}

/** Vencimento no mês; dia 31 cai no último dia dos meses curtos. */
export function dueDate(competence: string, day: number): string {
  const [y, m] = split(competence)
  const last = new Date(Date.UTC(y, m, 0)).getUTCDate()
  return `${competence}-${pad(Math.min(day, last))}`
}

export function currentCompetence(now = new Date()): string {
  return `${now.getFullYear()}-${pad(now.getMonth() + 1)}`
}

export const monthLong = (c: string) => `${LONG[split(c)[1] - 1]} ${split(c)[0]}`
export const monthShort = (c: string) => LONG[split(c)[1] - 1].slice(0, 3)
export const monthShortYear = (c: string) => `${monthShort(c)}/${String(split(c)[0]).slice(2)}`
export const dayMonth = (date: string) => `${date.slice(8, 10)}/${date.slice(5, 7)}`
