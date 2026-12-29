// Package report resume e confere o resultado da leitura.
package report

import (
	"encoding/csv"
	"fmt"
	"io"
	"sort"
	"strings"

	"helpix/tools/migrate/internal/parser"
)

type Key struct{ Competence, Bank string }

func Totals(txs []parser.Transaction) map[Key]int64 {
	totals := map[Key]int64{}
	for _, t := range txs {
		totals[Key{t.Competence, t.Bank}] += t.AmountCents
	}
	return totals
}

func sortedKeys(m map[Key]int64) []Key {
	keys := make([]Key, 0, len(m))
	for k := range m {
		keys = append(keys, k)
	}
	sort.Slice(keys, func(i, j int) bool {
		if keys[i].Competence != keys[j].Competence {
			return keys[i].Competence < keys[j].Competence
		}
		return keys[i].Bank < keys[j].Bank
	})
	return keys
}

func Cents(c int64) string {
	sign := ""
	if c < 0 {
		sign, c = "-", -c
	}
	return fmt.Sprintf("%s%d,%02d", sign, c/100, c%100)
}

func Write(w io.Writer, res *parser.Result) {
	fmt.Fprintf(w, "Lançamentos: %d · Contas: %d · Categorias: %d · Rejeitadas: %d · Ignoradas: %d\n", len(res.Transactions), len(res.Accounts), len(res.Categories), len(res.Rejected), len(res.Skipped))
	status := map[string]int{}
	for _, t := range res.Transactions {
		status[t.Status]++
	}
	fmt.Fprintf(w, "Pagos: %d · Pendentes: %d · Previstos: %d\n", status["paid"], status["pending"], status["planned"])
	fmt.Fprintln(w, "\nTotais por mês e banco")
	totals := Totals(res.Transactions)
	for _, k := range sortedKeys(totals) {
		fmt.Fprintf(w, "%s  %-24s %14s\n", k.Competence, k.Bank, Cents(totals[k]))
	}
	writeRows(w, "Linhas ignoradas", res.Skipped)
	writeRows(w, "Linhas rejeitadas", res.Rejected)
}

func writeRows(w io.Writer, title string, rows []parser.Rejected) {
	if len(rows) > 0 {
		fmt.Fprintln(w, "\n"+title)
		for _, r := range rows {
			fmt.Fprintf(w, "linha %d: %s | %s\n", r.Line, r.Reason, strings.Join(r.Row, " ; "))
		}
	}
}

// Compare confere os totais com um CSV "competencia;banco;total" tirado da planilha.
func Compare(expected io.Reader, res *parser.Result) ([]string, error) {
	cr := csv.NewReader(expected)
	cr.Comma = ';'
	cr.FieldsPerRecord = 3
	rows, err := cr.ReadAll()
	if err != nil {
		return nil, err
	}
	want := map[Key]int64{}
	for i, row := range rows {
		if i == 0 && strings.EqualFold(strings.TrimPrefix(row[0], "\ufeff"), "competencia") {
			continue
		}
		cents, err := parser.ParseBRL(row[2])
		if err != nil {
			return nil, fmt.Errorf("linha %d: %w", i+1, err)
		}
		want[Key{strings.TrimSpace(row[0]), strings.ToUpper(strings.TrimSpace(row[1]))}] += cents
	}
	got := Totals(res.Transactions)
	all := map[Key]int64{}
	for k := range want {
		all[k] = 0
	}
	for k := range got {
		all[k] = 0
	}
	var diffs []string
	for _, k := range sortedKeys(all) {
		g, inGot := got[k]
		e, inWant := want[k]
		if g != e || inGot != inWant {
			diffs = append(diffs, fmt.Sprintf("%s %s: planilha %s, importado %s", k.Competence, k.Bank, Cents(e), Cents(g)))
		}
	}
	return diffs, nil
}
