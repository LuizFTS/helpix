package services

import (
	"errors"
	"os"

	"github.com/wailsapp/wails/v3/pkg/application"
)

const maxImportBytes = 20 << 20

// FilesService abre e salva arquivos com os diálogos do sistema.
type FilesService struct{}

// SaveText pergunta onde salvar e devolve o caminho; vazio quando a pessoa cancela.
func (*FilesService) SaveText(filename, content string) (string, error) {
	path, err := application.Get().Dialog.SaveFile().SetFilename(filename).PromptForSingleSelection()
	if err != nil || path == "" {
		return "", ignoreCancel(err)
	}
	return path, os.WriteFile(path, []byte(content), 0o600)
}

// OpenCSV devolve o conteúdo do CSV escolhido; vazio quando a pessoa cancela.
func (*FilesService) OpenCSV() (string, error) {
	path, err := application.Get().Dialog.OpenFile().SetTitle("Importar CSV").AddFilter("CSV", "*.csv").PromptForSingleSelection()
	if err != nil || path == "" {
		return "", ignoreCancel(err)
	}
	info, err := os.Stat(path)
	if err != nil {
		return "", err
	}
	if info.Size() > maxImportBytes {
		return "", errors.New("arquivo grande demais (limite de 20 MB)")
	}
	b, err := os.ReadFile(path)
	return string(b), err
}

// ignoreCancel trata "cancelar" como resultado normal. O erro do Wails fica em um
// pacote interno, por isso a comparação é pelo texto.
func ignoreCancel(err error) error {
	if err != nil && err.Error() == "cancelled by user" {
		return nil
	}
	return err
}
