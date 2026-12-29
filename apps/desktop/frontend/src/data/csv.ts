import { formatBRL, parseBRL } from '../domain/money'
import type { Account, Category, Transaction, TxStatus } from '../domain/types'
import type { TxPatch } from './repository'

const HEADER = ['id', 'competencia', 'data', 'tipo', 'descricao', 'categoria', 'conta', 'parcela', 'valor', 'status']
const STATUS: Record<TxStatus, string> = { paid: 'pago', pending: 'pendente', planned: 'previsto' }

const quote = (s: string) => (/[;"\r\n]/.test(s) ? `"${s.replaceAll('"', '""')}"` : s)

export function toCsv(txs: Transaction[], accounts: Account[], categories: Category[]): string {
  const name = (items: { id: string; name: string }[], id: string | null) => items.find((i) => i.id === id)?.name ?? ''
  const rows = txs.map((t) => [
    t.id, t.competence, t.date ?? '', t.type === 'income' ? 'entrada' : 'despesa', t.description,
    name(categories, t.categoryId), name(accounts, t.accountId),
    t.installmentTotal ? `${t.installmentNumber}/${t.installmentTotal}` : '',
    formatBRL(t.amountCents).replace('R$ ', ''), STATUS[t.status],
  ])
  // O BOM faz o Excel reconhecer os acentos.
  return '\ufeff' + [HEADER, ...rows].map((r) => r.map(quote).join(';')).join('\r\n') + '\r\n'
}

export function splitCsv(text: string): string[][] {
  const rows: string[][] = [[]]
  let cell = ''
  let quoted = false
  const s = text.replace(/^\ufeff/, '')
  for (let i = 0; i < s.length; i++) {
    const c = s[i]
    if (quoted) {
      if (c !== '"') cell += c
      else if (s[i + 1] === '"') { cell += '"'; i++ }
      else quoted = false
    } else if (c === '"') quoted = true
    else if (c === ';' || c === '\n') {
      rows.at(-1)!.push(cell)
      cell = ''
      if (c === '\n') rows.push([])
    } else if (c !== '\r') cell += c
  }
  rows.at(-1)!.push(cell)
  return rows.filter((r) => r.some((c) => c.trim()))
}

export type ImportRow = TxPatch & { id: string | null }

/** Lê o formato gerado por `toCsv`. Com qualquer erro, quem chama não deve importar nada. */
export function fromCsv(text: string, accounts: Account[], categories: Category[]): { rows: ImportRow[]; errors: string[] } {
  const [header, ...lines] = splitCsv(text)
  if (!header || HEADER.some((h, i) => header[i]?.trim().toLowerCase() !== h)) {
    return { rows: [], errors: [`O cabeçalho deve ser: ${HEADER.join(';')}`] }
  }
  const errors: string[] = []
  const find = (items: { id: string; name: string }[], name: string) =>
    items.find((i) => i.name.toLowerCase() === name.toLowerCase())?.id
  const rows = lines.flatMap((line, i): ImportRow[] => {
    const [id, competence, date, type, description, category, account, installment, amount, status] = HEADER.map((_, c) => (line[c] ?? '').trim())
    const cents = parseBRL(amount)
    const statusKey = (Object.keys(STATUS) as TxStatus[]).find((k) => STATUS[k] === status.toLowerCase())
    const accountId = account ? find(accounts, account) : null
    const categoryId = category ? find(categories, category) : null
    const part = /^(\d+)\/(\d+)$/.exec(installment)
    const problem =
      !/^\d{4}-(0[1-9]|1[0-2])$/.test(competence) ? 'competência inválida'
      : date && !/^\d{4}-\d{2}-\d{2}$/.test(date) ? 'data inválida'
      : type !== 'entrada' && type !== 'despesa' ? 'tipo inválido'
      : !description ? 'descrição vazia'
      : cents === null ? 'valor inválido'
      : !statusKey ? 'status inválido'
      : id.includes('/') ? 'id inválido'
      : accountId === undefined ? `conta "${account}" não existe`
      : type === 'despesa' && !accountId ? 'despesa sem conta'
      : categoryId === undefined ? `categoria "${category}" não existe`
      : installment && !part ? 'parcela inválida'
      : null
    if (problem) {
      errors.push(`Linha ${i + 2}: ${problem}`)
      return []
    }
    return [{
      id: id || null, competence, date: date || null, type: type === 'entrada' ? 'income' : 'expense', description,
      categoryId, accountId, amountCents: cents!, status: statusKey,
      installmentNumber: part ? Number(part[1]) : null, installmentTotal: part ? Number(part[2]) : null,
    }]
  })
  return { rows, errors }
}
