package parser

import (
	"fmt"
	"regexp"
	"strconv"
	"strings"
)

var accents = strings.NewReplacer(
	"Á", "A", "À", "A", "Â", "A", "Ã", "A", "É", "E", "Ê", "E", "Í", "I",
	"Ó", "O", "Ô", "O", "Õ", "O", "Ú", "U", "Ü", "U", "Ç", "C",
)

func normalize(s string) string {
	return accents.Replace(strings.ToUpper(strings.Join(strings.Fields(s), " ")))
}

var nonSlug = regexp.MustCompile(`[^a-z0-9]+`)

func slug(s string) string {
	return strings.Trim(nonSlug.ReplaceAllString(strings.ToLower(normalize(s)), "-"), "-")
}

var brl = regexp.MustCompile(`^(-?)(\d{1,3}(?:\.\d{3})+|\d+)(?:,(\d{1,2}))?$`)

// ParseBRL segue os mesmos casos de contracts/test-cases/money.json.
func ParseBRL(text string) (int64, error) {
	s := strings.Join(strings.Fields(strings.ReplaceAll(strings.ReplaceAll(text, "\u00a0", " "), "R$", "")), "")
	m := brl.FindStringSubmatch(s)
	if m == nil {
		return 0, fmt.Errorf("valor inválido ou ambíguo %q", text)
	}
	whole, err := strconv.ParseInt(strings.ReplaceAll(m[2], ".", ""), 10, 64)
	if err != nil || whole > 1e12 {
		return 0, fmt.Errorf("valor fora do limite %q", text)
	}
	cents, _ := strconv.ParseInt((m[3] + "00")[:2], 10, 64)
	total := whole*100 + cents
	if m[1] == "-" {
		total = -total
	}
	return total, nil
}

var months = []string{"JAN", "FEV", "MAR", "ABR", "MAI", "JUN", "JUL", "AGO", "SET", "OUT", "NOV", "DEZ"}

func parseCompetence(year, month string) (string, error) {
	y, err := strconv.Atoi(strings.TrimSpace(year))
	if err != nil || y < 2000 || y > 2100 {
		return "", fmt.Errorf("ano inválido %q", year)
	}
	name := normalize(month)
	m, err := strconv.Atoi(name)
	if err != nil {
		for i, prefix := range months {
			if strings.HasPrefix(name, prefix) {
				m = i + 1
			}
		}
	}
	if m < 1 || m > 12 {
		return "", fmt.Errorf("mês inválido %q", month)
	}
	return fmt.Sprintf("%04d-%02d", y, m), nil
}
