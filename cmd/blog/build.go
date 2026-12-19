package main

import (
	"errors"
	"fmt"
	"log/slog"

	"github.com/danielronalds/danielronalds.github.io/internal/generation"
	"github.com/danielronalds/danielronalds.github.io/internal/parsing"
)

func handleBuild(args []string) (int, error) {
	if len(args) != 2 {
		return errCodeInvalidArguments, errors.New("usage: blog <src-dir> <dest-dir> | blog serve [-addr address] <directory>")
	}

	srcDir, destDir := args[0], args[1]
	routes, navigation, err := parsing.ParseRoutes(slog.Default(), srcDir, destDir)
	if err != nil {
		return errCodeFailedToParseRoutes, fmt.Errorf("an error occurred: %w", err)
	}

	if err := generation.Generate(srcDir, destDir, routes, navigation, parsing.ParseMarkdown); err != nil {
		return errCodeFailedToGenerate, fmt.Errorf("an error occurred: %w", err)
	}

	for _, route := range routes {
		fmt.Printf("%s -> %s\n", route.Src, route.Dest)
	}
	return 0, nil
}
