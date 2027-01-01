package parsing

import (
	"bytes"
	"fmt"
	"os"
	"regexp"

	"github.com/danielronalds/danielronalds.github.io/internal/site"
	"github.com/yuin/goldmark"
	"github.com/yuin/goldmark/extension"
	"github.com/yuin/goldmark/renderer/html"
	"gopkg.in/yaml.v3"
)

type markdownBody = []byte
type markdownMetadata = map[string]any

func ParseMarkdown(path string) (site.HTMLContent, error) {
	markdown, _, err := readMarkdown(path)
	if err != nil {
		return "", err
	}

	var renderedMarkdown bytes.Buffer
	if err := markdownParser.Convert(markdown, &renderedMarkdown); err != nil {
		return "", fmt.Errorf("render markdown file %q: %w", path, err)
	}

	return site.HTMLContent(renderedMarkdown.String()), nil
}

func readMarkdown(path string) (markdownBody, markdownMetadata, error) {
	markdown, err := os.ReadFile(path)
	if err != nil {
		return nil, nil, fmt.Errorf("read markdown file %q: %w", path, err)
	}

	header := frontMatter.FindSubmatch(markdown)
	if header == nil {
		return markdown, nil, nil
	}

	var metadata markdownMetadata
	if err := yaml.Unmarshal(header[1], &metadata); err != nil {
		return nil, nil, fmt.Errorf("parse front matter in %q: %w", path, err)
	}
	return markdown[len(header[0]):], metadata, nil
}

var frontMatter = regexp.MustCompile(`(?ms)\A---[ \t]*\r?\n(.*?)^---[ \t]*\r?(?:\n|\z)`)

var markdownParser = goldmark.New(
	goldmark.WithExtensions(extension.GFM),
	goldmark.WithRendererOptions(html.WithUnsafe()),
)
