export function formatBRL(cents: number): string {
  const abs = Math.abs(cents)
  const int = String(Math.floor(abs / 100)).replace(/\B(?=(\d{3})+$)/g, '.')
  return `${cents < 0 ? '-' : ''}R$ ${int},${String(abs % 100).padStart(2, '0')}`
}

/** Converte texto no padrão brasileiro em centavos. Formato ambíguo devolve `null`. */
export function parseBRL(text: string): number | null {
  const s = text.replace(/R\$|\s/g, '')
  const m = /^(-?)(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?$/.exec(s)
  if (!m) return null
  const cents = Number(m[2].replaceAll('.', '')) * 100 + Number((m[3] ?? '').padEnd(2, '0'))
  return m[1] && cents ? -cents : cents
}

/** Arredonda a metade para longe do zero, igual ao `round()` do Dart. */
export function roundHalfAway(x: number): number {
  return x < 0 ? -Math.round(-x) || 0 : Math.round(x)
}
