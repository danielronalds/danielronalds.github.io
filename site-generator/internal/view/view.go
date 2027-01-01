package view

import (
	"html/template"
	"io"
	"io/fs"

	"github.com/danielronalds/danielronalds.github.io/internal/site"
)

type View struct {
	rootTemplate *template.Template
}

type rootData struct {
	Content    template.HTML
	Navigation []site.NavigationLink
}

func Load(source fs.FS) (*View, error) {
	rootTemplate, err := template.ParseFS(source, "templates/root.tmpl.html")
	if err != nil {
		return nil, err
	}
	return &View{rootTemplate: rootTemplate}, nil
}

func (view *View) Render(writer io.Writer, content site.HTMLContent, navigation []site.NavigationLink) error {
	return view.rootTemplate.ExecuteTemplate(writer, "root", rootData{
		Content:    template.HTML(content),
		Navigation: navigation,
	})
}
