import { Window } from '@wailsio/runtime'
import { Copy, Minus, Square, X } from 'lucide-react'
import { useEffect, useState } from 'react'

// Fora do Wails (navegador, testes) não há janela para controlar.
const call = (action: Promise<unknown>) => void action.catch(() => {})
const BUTTON = 'flex w-12 items-center justify-center text-muted'

/** Barra da janela sem moldura. As margens da área de arrasto deixam livres as bordas de redimensionar. */
export function TitleBar({ sidebar = false }: { sidebar?: boolean }) {
  const [maximised, setMaximised] = useState(false)
  useEffect(() => {
    const sync = () => call(Window.IsMaximised().then(setMaximised))
    sync()
    window.addEventListener('resize', sync)
    return () => window.removeEventListener('resize', sync)
  }, [])

  return (
    <header className="relative flex h-10 shrink-0 select-none">
      <div className="titlebar-drag absolute inset-x-1.5 top-1.5 bottom-0" onDoubleClick={() => call(Window.ToggleMaximise())} />
      <div className={`pointer-events-none relative flex w-60 items-center gap-2 px-5 ${sidebar ? 'bg-ink text-white' : ''}`}>
        <span className={`rounded-lg p-1 ${sidebar ? 'bg-surface' : 'bg-ink'}`}><img src="/helpix-simbolo.svg" alt="" className="size-4" /></span>
        <span className="text-label font-bold">Helpix</span>
      </div>
      <div className="titlebar-controls relative ml-auto flex">
        <button type="button" aria-label="Minimizar" className={`${BUTTON} hover:bg-subtle`} onClick={() => call(Window.Minimise())}><Minus size={16} /></button>
        <button type="button" aria-label={maximised ? 'Restaurar' : 'Maximizar'} className={`${BUTTON} hover:bg-subtle`} onClick={() => call(Window.ToggleMaximise())}>
          {maximised ? <Copy size={14} className="-scale-x-100" /> : <Square size={13} />}
        </button>
        <button type="button" aria-label="Fechar janela" className={`${BUTTON} hover:bg-[#c42b1c] hover:text-white`} onClick={() => call(Window.Close())}><X size={17} /></button>
      </div>
    </header>
  )
}
