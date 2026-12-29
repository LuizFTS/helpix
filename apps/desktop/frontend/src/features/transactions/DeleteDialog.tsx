import { useEffect, useRef, useState } from 'react'
import { monthShortYear } from '../../domain/competence'
import { formatBRL } from '../../domain/money'
import { inSeries } from '../../domain/series'
import type { Transaction } from '../../domain/types'
import { errorMessage, useRepo } from '../../store'

/** Confirma a exclusão e, se houver parcelas ou recorrências, pergunta sobre as próximas. */
export function DeleteDialog({ items, onClose, onDeleted }: { items: Transaction[]; onClose: () => void; onDeleted: () => void }) {
  const repo = useRepo()
  const dialog = useRef<HTMLDialogElement>(null)
  // A seleção fica congelada: o que foi mostrado é exatamente o que será excluído.
  const [selected] = useState(items)
  const hasSeries = selected.some(inSeries)
  const [following, setFollowing] = useState<Transaction[] | null>(hasSeries ? null : [])
  const [error, setError] = useState('')
  useEffect(() => dialog.current?.showModal(), [])
  useEffect(() => {
    let active = true
    repo.findFollowing(selected).then(
      (found) => active && setFollowing(found),
      (e) => active && (setError(errorMessage(e)), setFollowing([])),
    )
    return () => { active = false }
  }, [repo, selected])

  const one = selected.length === 1
  const noun = selected.filter(inSeries).every((t) => t.installmentTotal) ? 'parcela' : 'lançamento'
  const more = following ?? []
  const months = more.map((t) => t.competence).sort()
  const total = more.reduce((sum, t) => sum + t.amountCents, 0)
  const confirm = (extra: Transaction[]) => {
    repo.delete(selected, extra)
    onDeleted()
  }

  return (
    <dialog ref={dialog} onClose={onClose} aria-labelledby="delete-title" className="m-auto w-[28rem] rounded-3xl bg-surface p-6 backdrop:bg-ink/40">
      <div className="flex flex-col gap-4">
        <h2 id="delete-title">{one ? `Excluir “${selected[0].description}”?` : `Excluir ${selected.length} lançamentos?`}</h2>
        {following === null && <p role="status" className="text-muted">Procurando os próximos meses…</p>}
        {more.length > 0 && (
          <>
            <p>
              {more.length === 1 ? `Há mais 1 ${noun}` : `Há mais ${more.length} ${noun}s`} {months[0] === months.at(-1) ? `em ${monthShortYear(months[0])}` : `de ${monthShortYear(months[0])} a ${monthShortYear(months.at(-1)!)}`}, somando {formatBRL(total)}. Excluir também?
            </p>
            <p className="text-xs text-muted">Os meses anteriores nunca são excluídos.</p>
          </>
        )}
        {error && <p role="alert" className="text-remaining-text">{error}</p>}
        <div className="flex flex-col gap-2">
          {more.length > 0 && <button type="button" className="btn-danger" onClick={() => confirm(more)}>Excluir este mês e os próximos ({selected.length + more.length})</button>}
          <button type="button" className={more.length || following === null ? 'btn-plain border border-outline-variant' : 'btn-danger'} onClick={() => confirm([])}>
            {more.length === 0 && following ? 'Excluir' : one ? 'Excluir só este' : `Excluir só os ${selected.length} selecionados`}
          </button>
          <button type="button" autoFocus className="btn-plain shadow-none" onClick={onClose}>Cancelar</button>
        </div>
      </div>
    </dialog>
  )
}
