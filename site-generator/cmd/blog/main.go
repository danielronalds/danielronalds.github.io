package main

import (
	"fmt"
	"os"
)

func main() {
	exitCode, err := handleArgs(os.Args[1:])
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
	}
	os.Exit(exitCode)
}

func handleArgs(args []string) (int, error) {
	if len(args) > 0 && args[0] == "serve" {
		return handleServe(args[1:])
	}
	return handleBuild(args)
}
