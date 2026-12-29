package parser

import (
	"bytes"
	"crypto/sha256"
	"encoding/csv"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"strconv"
	"strings"
)

type Transaction struct {
	ID                string  `firestore:"-"`
	Line              int     `firestore:"-"`
	Bank              string  `firestore:"-"`
	Description       string  `firestore:"description"`
	AmountCents       int64   `firestore:"amountCents"`
	Type              string  `firestore:"type"`
	Competence        string  `firestore:"competence"`
	Date              *string `firestore:"date"`
	AccountID         *string `firestore:"accountId"`
	CategoryID        *string `firestore:"categoryId"`
	Status            string  `firestore:"status"`
	PaidAt            *string `firestore:"paidAt"`
	PlanID            *string `firestore:"planId"`
	InstallmentNumber *int    `firestore:"installmentNumber"`
	InstallmentTotal  *int    `firestore:"installmentTotal"`
	RecurrenceID      *string `firestore:"recurrenceId"`
	Source            string  `firestore:"source"`
	LegacyKind        *string `firestore:"legacyKind"`
}

type Account struct {
	Name   string  `firestore:"name"`
	Kind   string  `firestore:"kind"`
	Color  *string `firestore:"color"`
	DueDay *int    `firestore:"dueDay"`
}

type Category struct {
	Name  string  `firestore:"name"`
	Icon  *string `firestore:"icon"`
	Color *string `firestore:"color"`
}

type Rejected struct {
	Line   int
	Reason string
	Row    []string
}

type Result struct {
	Transactions []Transaction
	Accounts     map[string]Account
	Categories   map[string]Category
	Rejected     []Rejected
	// Skipped são linhas sem descrição e com valor zero: não alteram nenhum total.
	Skipped []Rejected
}

// Parse lê o CSV (vírgula ou ponto e vírgula). Linhas com problema vão para Rejected, nunca são descartadas em silêncio.
func Parse(r io.Reader, cfg Config) (*Result, error) {
	raw, err := io.ReadAll(r)
	if err != nil {
		return nil, err
	}
	raw = bytes.TrimPrefix(raw, []byte("\xef\xbb\xbf"))
	first, _, _ := bytes.Cut(raw, []byte("\n"))
	cr := csv.NewReader(bytes.NewReader(raw))
	cr.FieldsPerRecord = -1
	if bytes.Count(first, []byte(";")) > bytes.Count(first, []byte(",")) {
		cr.Comma = ';'
	}
	header, err := cr.Read()
	if err != nil {
		return nil, fmt.Errorf("cabeçalho: %w", err)
	}

	idx := map[string]int{}
	for name, ref := range map[string]string{
		"year": cfg.Columns.Year, "month": cfg.Columns.Month, "description": cfg.Columns.Description,
		"amount": cfg.Columns.Amount, "bank": cfg.Columns.Bank, "category": cfg.Columns.Category,
		"number": cfg.Columns.InstallmentNumber, "total": cfg.Columns.InstallmentTotal,
	} {
		i, err := columnIndex(header, ref)
		if err != nil {
			return nil, fmt.Errorf("%s: %w", name, err)
		}
		idx[name] = i
	}

	income := map[string]bool{}
	for _, b := range cfg.IncomeBanks {
		income[normalize(b)] = true
	}
	accounts := map[string]AccountConfig{}
	for bank, a := range cfg.Accounts {
		accounts[normalize(bank)] = a
	}

	totals := map[string]int{}
	for description, total := range cfg.InstallmentTotals {
		totals[normalize(description)] = total
	}

	res := &Result{Accounts: map[string]Account{}, Categories: map[string]Category{}}
	seen := map[string]int{}
	for {
		row, err := cr.Read()
		if errors.Is(err, io.EOF) {
			return res, nil
		}
		if err != nil {
			return nil, err
		}
		line, _ := cr.FieldPos(0)
		if strings.TrimSpace(strings.Join(row, "")) == "" {
			continue
		}
		get := func(name string) string {
			if i := idx[name]; i < len(row) {
				return strings.TrimSpace(row[i])
			}
			return ""
		}
		if get("description") == "" {
			if cents, err := ParseBRL(get("amount")); err == nil && cents == 0 {
				res.Skipped = append(res.Skipped, Rejected{Line: line, Reason: "sem descrição e com valor zero", Row: row})
				continue
			}
		}
		tx, err := parseRow(get, cfg.PaidBefore, totals, income, accounts, res)
		if err != nil {
			res.Rejected = append(res.Rejected, Rejected{Line: line, Reason: err.Error(), Row: row})
			continue
		}
		tx.Line = line
		tx.ID = rowID(tx, get, seen)
		res.Transactions = append(res.Transactions, tx)
	}
}

func parseRow(get func(string) string, paidBefore string, totals map[string]int, income map[string]bool, accounts map[string]AccountConfig, res *Result) (Transaction, error) {
	tx := Transaction{Type: "expense", Status: "pending", Source: "sheet"}
	var err error
	if tx.Competence, err = parseCompetence(get("year"), get("month")); err != nil {
		return tx, err
	}
	if tx.Description = get("description"); tx.Description == "" {
		return tx, errors.New("descrição vazia")
	}
	if tx.AmountCents, err = ParseBRL(get("amount")); err != nil {
		return tx, err
	}
	bank := normalize(get("bank"))
	if bank == "" {
		return tx, errors.New("banco vazio")
	}
	total := get("total")
	if t := totals[normalize(tx.Description)]; t > 0 && total == "" && get("number") != "" {
		total = strconv.Itoa(t)
	}
	if tx.InstallmentNumber, tx.InstallmentTotal, err = parseInstallment(get("number"), total); err != nil {
		return tx, err
	}

	// Daqui em diante a linha é válida: só então contas e categorias são registradas.
	switch {
	case tx.AmountCents == 0:
		tx.Status = "planned"
	case tx.Competence < paidBefore:
		tx.Status = "paid"
	}
	tx.Bank = bank
	if income[bank] {
		tx.Type = "income"
	} else {
		id := slug(bank)
		a, found := accounts[bank]
		if !found {
			a = AccountConfig{Name: get("bank"), Kind: "card"}
		}
		if _, exists := res.Accounts[id]; !exists {
			res.Accounts[id] = Account{Name: a.Name, Kind: a.Kind, DueDay: a.DueDay}
		}
		tx.AccountID = &id
	}
	switch category := normalize(get("category")); category {
	case "":
	case "FIXA", "PARCELA":
		kind := map[string]string{"FIXA": "fixed", "PARCELA": "installment"}[category]
		tx.LegacyKind = &kind
	default:
		id := slug(category)
		if _, exists := res.Categories[id]; !exists {
			res.Categories[id] = Category{Name: get("category")}
		}
		tx.CategoryID = &id
	}
	return tx, nil
}

func parseInstallment(number, total string) (*int, *int, error) {
	if number == "" && total == "" {
		return nil, nil, nil
	}
	n, errN := strconv.Atoi(number)
	t, errT := strconv.Atoi(total)
	if errN != nil || errT != nil || n < 1 || n > t {
		return nil, nil, fmt.Errorf("parcela inválida %q de %q", number, total)
	}
	return &n, &t, nil
}

// rowID depende do conteúdo e não da posição: inserir linhas na planilha não muda os
// demais IDs. Linhas idênticas são diferenciadas pela ordem em que aparecem.
func rowID(tx Transaction, get func(string) string, seen map[string]int) string {
	key := strings.Join([]string{tx.Competence, tx.Bank, normalize(tx.Description), strconv.FormatInt(tx.AmountCents, 10), get("number"), get("total")}, "\x1f")
	seen[key]++
	sum := sha256.Sum256([]byte(key + "\x1f" + strconv.Itoa(seen[key])))
	return "sheet-" + hex.EncodeToString(sum[:])[:24]
}
