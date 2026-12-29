// Package parser transforma o CSV da aba DB em documentos do Helpix.
package parser

import (
	"encoding/json"
	"fmt"
	"os"
	"strings"
)

// Columns aponta cada campo para o nome do cabeçalho ou para a letra da coluna na planilha.
type Columns struct {
	Year              string `json:"year"`
	Month             string `json:"month"`
	Description       string `json:"description"`
	Amount            string `json:"amount"`
	Bank              string `json:"bank"`
	Category          string `json:"category"`
	InstallmentNumber string `json:"installmentNumber"`
	InstallmentTotal  string `json:"installmentTotal"`
}

type AccountConfig struct {
	Name   string `json:"name"`
	Kind   string `json:"kind"`
	DueDay *int   `json:"dueDay"`
}

type Config struct {
	Columns     Columns                  `json:"columns"`
	IncomeBanks []string                 `json:"incomeBanks"`
	Accounts    map[string]AccountConfig `json:"accounts"`
	// InstallmentTotals completa o total de parcelas, por descrição, onde a planilha deixou em branco.
	InstallmentTotals map[string]int `json:"installmentTotals"`
	// PaidBefore (YYYY-MM) importa como pagos os meses anteriores. Vem da linha de comando.
	PaidBefore string `json:"-"`
}

func LoadConfig(path string) (Config, error) {
	var c Config
	b, err := os.ReadFile(path)
	if err != nil {
		return c, err
	}
	if err := json.Unmarshal(b, &c); err != nil {
		return c, fmt.Errorf("%s: %w", path, err)
	}
	for bank, a := range c.Accounts {
		switch a.Kind {
		case "card", "bank", "pix", "loan":
		default:
			return c, fmt.Errorf("conta %s: kind inválido %q", bank, a.Kind)
		}
	}
	return c, nil
}

// columnIndex resolve o cabeçalho (sem diferenciar maiúsculas nem acentos) ou a letra da coluna.
func columnIndex(header []string, ref string) (int, error) {
	for i, h := range header {
		if ref != "" && normalize(h) == normalize(ref) {
			return i, nil
		}
	}
	if len(ref) == 1 || len(ref) == 2 {
		n := 0
		for _, r := range strings.ToUpper(ref) {
			if r < 'A' || r > 'Z' {
				n = 0
				break
			}
			n = n*26 + int(r-'A') + 1
		}
		if n > 0 && n <= len(header) {
			return n - 1, nil
		}
	}
	return 0, fmt.Errorf("coluna %q não encontrada no cabeçalho %q", ref, header)
}
