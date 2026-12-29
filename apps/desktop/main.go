package main

import (
	"embed"
	"log"

	"github.com/wailsapp/wails/v3/pkg/application"

	"helpix/apps/desktop/services"
)

//go:embed all:frontend/dist
var assets embed.FS

func main() {
	app := application.New(application.Options{
		Name:        "Helpix",
		Description: "Controle financeiro pessoal",
		Services: []application.Service{
			application.NewService(&services.AuthService{}),
			application.NewService(&services.FilesService{}),
		},
		Assets: application.AssetOptions{
			Handler: application.AssetFileServerFS(assets),
		},
		Mac: application.MacOptions{
			ApplicationShouldTerminateAfterLastWindowClosed: true,
		},
	})

	app.Window.NewWithOptions(application.WebviewWindowOptions{
		Title:            "Helpix",
		Width:            1280,
		Height:           800,
		MinWidth:         1100,
		MinHeight:        680,
		Frameless:        true, // a barra é frontend/src/TitleBar.tsx
		BackgroundColour: application.NewRGB(244, 243, 239),
		URL:              "/",
		Windows:          application.WindowsWindow{NonClientRegionSupport: true},
	})

	if err := app.Run(); err != nil {
		log.Fatal(err)
	}
}
