// Comando migrate importa a aba DB da planilha para o Firestore.
package main

import (
	"context"
	"errors"
	"flag"
	"fmt"
	"os"
	"time"

	"helpix/tools/migrate/internal/importer"
	"helpix/tools/migrate/internal/parser"
	"helpix/tools/migrate/internal/report"
)

func main() {
	if err := run(); err != nil {
		fmt.Fprintln(os.Stderr, "erro:", err)
		os.Exit(1)
	}
}

func run() error {
	csvPath := flag.String("csv", "", "CSV exportado da aba DB")
	configPath := flag.String("config", "config.json", "mapeamento das colunas")
	expectedPath := flag.String("expected", "", "CSV competencia;banco;total para conferência")
	commit := flag.Bool("commit", false, "grava no Firestore (sem isto, só simula)")
	project := flag.String("project", "", "ID do projeto Firebase")
	uid := flag.String("uid", "", "UID do usuário no Firebase Auth")
	paidBefore := flag.String("paid-before", time.Now().Format("2006-01"), "importa como pagos os meses anteriores a este (AAAA-MM)")
	flag.Parse()

	if *csvPath == "" {
		return errors.New("informe -csv")
	}
	cfg, err := parser.LoadConfig(*configPath)
	if err != nil {
		return err
	}
	if _, err := time.Parse("2006-01", *paidBefore); err != nil {
		return fmt.Errorf("-paid-before: use AAAA-MM, não %q", *paidBefore)
	}
	cfg.PaidBefore = *paidBefore
	fmt.Println("Meses anteriores a", *paidBefore, "entram como pagos.")
	f, err := os.Open(*csvPath)
	if err != nil {
		return err
	}
	defer f.Close()
	res, err := parser.Parse(f, cfg)
	if err != nil {
		return err
	}
	report.Write(os.Stdout, res)

	if *expectedPath != "" {
		e, err := os.Open(*expectedPath)
		if err != nil {
			return err
		}
		defer e.Close()
		diffs, err := report.Compare(e, res)
		if err != nil {
			return err
		}
		for _, d := range diffs {
			fmt.Println("DIFERENÇA", d)
		}
		if len(diffs) > 0 {
			return fmt.Errorf("%d totais não batem com a planilha", len(diffs))
		}
		fmt.Println("\nTodos os totais batem com a planilha.")
	}

	if !*commit {
		fmt.Println("\nSimulação: nada foi gravado.")
		return nil
	}
	switch {
	case *project == "" || *uid == "":
		return errors.New("-commit exige -project e -uid")
	case *expectedPath == "":
		return errors.New("-commit exige -expected, para conferir os totais antes de gravar")
	case len(res.Rejected) > 0:
		return errors.New("há linhas rejeitadas; corrija o CSV antes de gravar")
	}
	if err := importer.Import(context.Background(), *project, *uid, res); err != nil {
		return err
	}
	fmt.Printf("\n%d lançamentos gravados em users/%s.\n", len(res.Transactions), *uid)
	return nil
}
