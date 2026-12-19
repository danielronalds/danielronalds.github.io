package parsing

import (
	"fmt"
	"io/fs"
	"log/slog"
	"net/url"
	"os"
	"path/filepath"
	"sort"
	"strings"
	"unicode"
	"unicode/utf8"

	"github.com/danielronalds/danielronalds.github.io/internal/site"
)

func ParseRoutes(logger *slog.Logger, srcDir, destDir string) ([]site.Route, []site.NavigationLink, error) {
	sourceInfo, err := os.Lstat(srcDir)
	if err != nil {
		return nil, nil, fmt.Errorf("inspect source directory %q: %w", srcDir, err)
	}

	if !sourceInfo.IsDir() {
		return nil, nil, fmt.Errorf("source path %q is not a directory", srcDir)
	}

	routes := make([]site.Route, 0)
	sourcesByDestination := make(map[string]string)

	err = filepath.WalkDir(srcDir, func(path string, entry fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			return walkErr
		}

		if path == srcDir {
			return nil
		}

		if entry.Type()&os.ModeSymlink != 0 {
			logger.Warn("skipping symbolic link", "path", path, "reason", "symbolic links are not supported")
			return nil
		}

		if strings.HasPrefix(entry.Name(), ".") {
			logger.Debug("skipping hidden path", "path", path, "reason", "hidden path")
			if entry.IsDir() {
				return fs.SkipDir
			}
			return nil
		}

		if entry.IsDir() {
			if path == filepath.Join(srcDir, "assets") {
				return fs.SkipDir
			}
			return nil
		}

		if filepath.Ext(entry.Name()) != ".md" {
			logger.Debug("skipping file", "path", path, "reason", "unsupported file type")
			return nil
		}

		relativePath, err := filepath.Rel(srcDir, path)
		if err != nil {
			return fmt.Errorf("calculate path relative to source directory for %q: %w", path, err)
		}

		var destinationPath string
		if entry.Name() == "index.md" {
			destinationPath = filepath.Join(destDir, filepath.Dir(relativePath), "index.html")
		} else {
			pagePath := strings.TrimSuffix(relativePath, ".md")
			destinationPath = filepath.Join(destDir, pagePath, "index.html")
		}

		if existingSource, exists := sourcesByDestination[destinationPath]; exists {
			return fmt.Errorf(
				"route destination collision: %q and %q both map to %q",
				existingSource,
				path,
				destinationPath,
			)
		}

		sourcesByDestination[destinationPath] = path
		routes = append(routes, site.Route{Src: path, Dest: destinationPath})
		return nil
	})
	if err != nil {
		return nil, nil, fmt.Errorf("parse routes from %q: %w", srcDir, err)
	}

	sort.Slice(routes, func(leftIndex, rightIndex int) bool {
		return routes[leftIndex].Src < routes[rightIndex].Src
	})

	navigation, err := navigationLinks(routes, destDir)
	if err != nil {
		return nil, nil, err
	}
	return routes, navigation, nil
}

func navigationLinks(routes []site.Route, destDir string) ([]site.NavigationLink, error) {
	destinationRoot := filepath.Clean(destDir)
	var navigation []site.NavigationLink
	weights := make(map[string]int)
	for _, route := range routes {
		directory := filepath.Dir(route.Dest)
		var link site.NavigationLink
		switch {
		case directory == destinationRoot:
			link = site.NavigationLink{Label: "Home", URL: "/"}
		case filepath.Dir(directory) == destinationRoot:
			folderName := filepath.Base(directory)
			words := strings.Fields(strings.ReplaceAll(folderName, "-", " "))
			for index, word := range words {
				firstRune, size := utf8.DecodeRuneInString(word)
				words[index] = string(unicode.ToTitle(firstRune)) + word[size:]
			}
			label := strings.Join(words, " ")
			if label == "" {
				label = folderName
			}
			link = site.NavigationLink{
				Label: label,
				URL:   "/" + url.PathEscape(folderName) + "/",
			}
		default:
			continue
		}
		_, metadata, err := readMarkdown(route.Src)
		if err != nil {
			return nil, err
		}
		if value, exists := metadata["nav_weight"]; exists {
			weight, ok := value.(int)
			if !ok {
				return nil, fmt.Errorf("nav_weight in %q must be an integer", route.Src)
			}
			weights[link.URL] = weight
		}
		navigation = append(navigation, link)
	}

	sort.SliceStable(navigation, func(leftIndex, rightIndex int) bool {
		leftWeight, leftWeighted := weights[navigation[leftIndex].URL]
		rightWeight, rightWeighted := weights[navigation[rightIndex].URL]
		if leftWeighted != rightWeighted {
			return leftWeighted
		}
		return leftWeight < rightWeight
	})
	return navigation, nil
}
