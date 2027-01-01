package generation

import (
	"errors"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
)

func copyAssets(source fs.FS, destination string) error {
	return fs.WalkDir(source, "assets", func(filename string, entry fs.DirEntry, walkErr error) error {
		if walkErr != nil {
			if filename == "assets" && errors.Is(walkErr, fs.ErrNotExist) {
				return nil
			}
			return walkErr
		}
		if strings.HasPrefix(entry.Name(), ".") && entry.IsDir() {
			return fs.SkipDir
		}
		if strings.HasPrefix(entry.Name(), ".") || !entry.Type().IsRegular() {
			return nil
		}

		content, err := fs.ReadFile(source, filename)
		if err != nil {
			return err
		}
		outputPath := filepath.Join(destination, filepath.FromSlash(filename))
		if err := os.MkdirAll(filepath.Dir(outputPath), 0o755); err != nil {
			return err
		}
		return os.WriteFile(outputPath, content, 0o644)
	})
}
