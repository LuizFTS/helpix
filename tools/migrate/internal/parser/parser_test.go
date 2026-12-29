package parser

import (
	"encoding/json"
	"os"
	"strings"
	"testing"
)

var cfg = Config{
	Columns:     Columns{Year: "ANO", Month: "MES", Description: "D", Amount: "VALOR", Bank: "BANCO", Category: "CATEGORIA", InstallmentNumber: "F", InstallmentTotal: "G"},
	IncomeBanks: []string{"ENTRADAS"},
	Accounts:    map[string]AccountConfig{"EMPRESTIMO": {Name: "Empréstimos", Kind: "loan"}},
}

const header = "ANO,MES,BANCO,ITEM,VALOR,PARC,DE,CATEGORIA,DATA,CONF\n"

func parse(t *testing.T, c Config, body string) *Result {
	t.Helper()
	res, err := Parse(strings.NewReader("\ufeff"+header+body), c)
	if err != nil {
		t.Fatal(err)
	}
	return res
}

func TestContractMoney(t *testing.T) {
	b, err := os.ReadFile("../../../../contracts/test-cases/money.json")
	if err != nil {
		t.Fatal(err)
	}
	var cases []struct {
		Fn, Name string
		Input    struct{ Text string }
		Expected json.RawMessage
	}
	if err := json.Unmarshal(b, &cases); err != nil {
		t.Fatal(err)
	}
	for _, c := range cases {
		if c.Fn != "parseBRL" {
			continue
		}
		got, err := ParseBRL(c.Input.Text)
		var want *int64
		_ = json.Unmarshal(c.Expected, &want)
		if (want == nil) != (err != nil) || (want != nil && *want != got) {
			t.Errorf("%s: %d, %v; esperado %s", c.Name, got, err, c.Expected)
		}
	}
}

func TestParse(t *testing.T) {
	res := parse(t, cfg, `2026,12,ENTRADAS,Salário,"9.984,32",,,,lixo,OK
2026,Dezembro,NUBANK,GOOGLE AI PRO,"96,99",,,FIXA,Dec-26,
2026,12,EMPRESTIMO,Carro,"500,00",3,18,PARCELA,,OK
2026,12,NUBANK,Estorno,"-7,99",,,Alimentação,,
2026,12,NUBANK,Projeção,0,,,,,
,,,,,,,,,
`)
	if len(res.Rejected) != 0 || len(res.Transactions) != 5 {
		t.Fatalf("%+v", res)
	}
	tx := res.Transactions
	if tx[0].Type != "income" || tx[0].AccountID != nil || tx[0].Status != "pending" || tx[0].AmountCents != 998432 {
		t.Errorf("entrada: %+v", tx[0])
	}
	if tx[1].Competence != "2026-12" || tx[1].CategoryID != nil || *tx[1].LegacyKind != "fixed" || tx[1].Status != "pending" {
		t.Errorf("fixa: %+v", tx[1])
	}
	if *tx[2].InstallmentNumber != 3 || *tx[2].InstallmentTotal != 18 || res.Accounts["emprestimo"].Kind != "loan" {
		t.Errorf("empréstimo: %+v", tx[2])
	}
	if tx[3].AmountCents != -799 || *tx[3].CategoryID != "alimentacao" {
		t.Errorf("estorno: %+v", tx[3])
	}
	if tx[4].Status != "planned" {
		t.Errorf("projeção: %+v", tx[4])
	}
}

func TestRejectsWithoutSideEffects(t *testing.T) {
	res := parse(t, cfg, `2026,13,X,a,"1,00",,,,,
2026,12,X,,"1,00",,,,,
2026,12,X,a,12.50,,,,,
2026,12,X,a,"1,00",5,3,,,
`)
	if len(res.Rejected) != 4 || len(res.Transactions) != 0 || len(res.Accounts) != 0 {
		t.Fatalf("%+v", res)
	}
	if res.Rejected[0].Line != 2 {
		t.Errorf("linha %d", res.Rejected[0].Line)
	}
}

func TestIDsAreStableAndUnique(t *testing.T) {
	row := "2026,12,NUBANK,Uber,\"10,00\",,,,,\n"
	a := parse(t, cfg, row+row).Transactions
	b := parse(t, cfg, "2026,11,NUBANK,Novo,\"1,00\",,,,,\n"+row+row).Transactions
	if a[0].ID == a[1].ID {
		t.Error("linhas iguais com o mesmo ID")
	}
	if a[0].ID != b[1].ID || a[1].ID != b[2].ID {
		t.Error("inserir uma linha mudou os IDs")
	}
}

func TestPaidBefore(t *testing.T) {
	c := cfg
	c.PaidBefore = "2026-12"
	res := parse(t, c, `2026,11,X,a,"1,00",,,,,
2026,12,X,a,"1,00",,,,,
2027,1,X,a,"1,00",,,,,
2026,11,X,a,0,,,,,
`)
	for i, want := range []string{"paid", "pending", "pending", "planned"} {
		if got := res.Transactions[i].Status; got != want {
			t.Errorf("linha %d: %s, esperado %s", i, got, want)
		}
	}
}

func TestInstallmentTotalsAndSkipped(t *testing.T) {
	c := cfg
	c.InstallmentTotals = map[string]int{"Carro": 10}
	res := parse(t, c, `2026,11,X,CARRO,"1,00",3,,,,
2026,11,X,Carro,"1,00",3,12,,,
2026,11,X,Carro,"1,00",,,,,
2026,11,X,,0,,,,,
`)
	tx := res.Transactions
	if len(tx) != 3 || len(res.Rejected) != 0 || len(res.Skipped) != 1 {
		t.Fatalf("%+v", res)
	}
	if *tx[0].InstallmentTotal != 10 || *tx[1].InstallmentTotal != 12 || tx[2].InstallmentTotal != nil {
		t.Errorf("%+v", tx)
	}
}
