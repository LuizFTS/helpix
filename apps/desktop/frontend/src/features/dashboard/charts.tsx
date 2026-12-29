import { Area, AreaChart, Bar, BarChart, CartesianGrid, ResponsiveContainer, Tooltip, XAxis, YAxis } from 'recharts'
import { monthShort, monthShortYear } from '../../domain/competence'
import { formatBRL } from '../../domain/money'

const tick = { fontSize: 12, fill: '#5f5e5e' }
const tooltip = {
  formatter: (v: unknown) => formatBRL(Number(v)),
  labelFormatter: (c: unknown) => monthShortYear(String(c)),
  contentStyle: { borderRadius: 12, border: '1px solid #e5e2e1', fontSize: 12 },
}

const Legend = () => (
  <div className="flex gap-3 text-xs font-semibold text-muted">
    <span className="flex items-center gap-1"><i className="size-2.5 rounded-full bg-primary" />Entradas</span>
    <span className="flex items-center gap-1"><i className="size-2.5 rounded-full bg-ink" />Despesas</span>
  </div>
)

export function MonthsChart({ data }: { data: { competence: string; incomeCents: number; expenseCents: number }[] }) {
  return (
    <section className="card flex flex-col gap-3 p-5">
      <div className="flex items-start justify-between">
        <div>
          <h2>Últimos 6 meses</h2>
          <p className="text-xs text-muted">Entradas e despesas</p>
        </div>
        <Legend />
      </div>
      <ResponsiveContainer width="100%" height={160}>
        <BarChart data={data} barGap={4} margin={{ top: 4, right: 0, bottom: 0, left: 0 }}>
          <XAxis dataKey="competence" tickFormatter={monthShort} tick={tick} axisLine={{ stroke: '#e5e2e1' }} tickLine={false} />
          <Tooltip {...tooltip} cursor={{ fill: '#f4f3ef' }} />
          <Bar dataKey="incomeCents" name="Entradas" fill="#1fa971" barSize={10} radius={[4, 4, 0, 0]} />
          <Bar dataKey="expenseCents" name="Despesas" fill="#161616" barSize={10} radius={[4, 4, 0, 0]} />
        </BarChart>
      </ResponsiveContainer>
    </section>
  )
}

export function ProjectionChart({ data }: { data: { competence: string; balanceCents: number }[] }) {
  return (
    <ResponsiveContainer width="100%" height={180}>
      <AreaChart data={data} margin={{ top: 8, right: 12, bottom: 0, left: 12 }}>
        <CartesianGrid vertical={false} stroke="#e5e2e1" strokeDasharray="3 3" />
        <XAxis dataKey="competence" tickFormatter={monthShort} tick={tick} axisLine={false} tickLine={false} />
        <YAxis hide domain={['auto', 'auto']} />
        <Tooltip {...tooltip} />
        <Area type="monotone" dataKey="balanceCents" name="Saldo acumulado" stroke="#1fa971" strokeWidth={2.5} fill="#1fa971" fillOpacity={0.12} dot={{ r: 3, fill: '#fff' }} />
      </AreaChart>
    </ResponsiveContainer>
  )
}
