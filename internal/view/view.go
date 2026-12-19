package view

import (
	"bytes"
	"crypto/sha256"
	"embed"
	"fmt"
	"html/template"
	"io"
	"os"
	"path"
	"path/filepath"

	"github.com/danielronalds/danielronalds.github.io/internal/site"
)

//go:embed templates/root.tmpl.html
var templateFiles embed.FS

var rootTemplate = template.Must(template.ParseFS(templateFiles, "templates/root.tmpl.html"))

//go:embed assets/style.css
var stylesheet []byte

//go:embed assets/JetBrainsMonoNerdFontMono-Regular.woff2
var font []byte

//go:embed assets/JetBrainsMonoNerdFontMono-Regular.LICENSE.txt
var fontLicense []byte

var assetVersion = sha256.Sum256(bytes.Join([][]byte{stylesheet, font, fontLicense}, nil))
var assetPath = path.Join("assets", fmt.Sprintf("%x", assetVersion[:8]))

type rootData struct {
	Content       template.HTML
	StylesheetURL string
}

func Render(writer io.Writer, content site.HTMLContent) error {
	return rootTemplate.ExecuteTemplate(writer, "root", rootData{
		Content:       template.HTML(content),
		StylesheetURL: "/" + path.Join(assetPath, "style.css"),
	})
}

func WriteAssets(destination string) error {
	directory := filepath.Join(destination, filepath.FromSlash(assetPath))
	if err := os.MkdirAll(directory, 0o755); err != nil {
		return err
	}

	assets := map[string][]byte{
		"style.css": stylesheet,
		"JetBrainsMonoNerdFontMono-Regular.woff2":       font,
		"JetBrainsMonoNerdFontMono-Regular.LICENSE.txt": fontLicense,
	}
	for name, content := range assets {
		if err := os.WriteFile(filepath.Join(directory, name), content, 0o644); err != nil {
			return err
		}
	}
	return nil
}
