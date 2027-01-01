package generation

import (
	"bytes"
	"fmt"
	"os"
	"path/filepath"

	"github.com/danielronalds/danielronalds.github.io/internal/site"
	"github.com/danielronalds/danielronalds.github.io/internal/view"
)

type MarkdownParser func(path string) (site.HTMLContent, error)

func Generate(srcDir, destDir string, routes []site.Route, navigation []site.NavigationLink, parseMarkdown MarkdownParser) error {
	source, err := os.OpenRoot(srcDir)
	if err != nil {
		return fmt.Errorf("open source directory: %w", err)
	}
	defer source.Close()

	siteView, err := view.Load(source.FS())
	if err != nil {
		return fmt.Errorf("load root template: %w", err)
	}

	if err := os.RemoveAll(destDir); err != nil {
		return fmt.Errorf("clean destination directory %q: %w", destDir, err)
	}
	if len(routes) == 0 {
		return nil
	}

	if err := copyAssets(source.FS(), destDir); err != nil {
		return fmt.Errorf("copy site assets: %w", err)
	}

	for _, route := range routes {
		content, err := parseMarkdown(route.Src)
		if err != nil {
			return fmt.Errorf("parse markdown source %q: %w", route.Src, err)
		}

		var renderedPage bytes.Buffer
		if err := siteView.Render(&renderedPage, content, navigation); err != nil {
			return fmt.Errorf("render source %q for destination %q: %w", route.Src, route.Dest, err)
		}

		destinationDirectory := filepath.Dir(route.Dest)
		if err := os.MkdirAll(destinationDirectory, 0o755); err != nil {
			return fmt.Errorf("create destination directory %q: %w", destinationDirectory, err)
		}

		if err := os.WriteFile(route.Dest, renderedPage.Bytes(), 0o644); err != nil {
			return fmt.Errorf("write generated page %q: %w", route.Dest, err)
		}
	}

	return nil
}
