package main

import (
	"flag"
	"fmt"
	"net/http"
	"os"
)

func handleServe(args []string) (int, error) {
	flagSet := flag.NewFlagSet("blog serve", flag.ContinueOnError)
	address := flagSet.String("addr", "127.0.0.1:8000", "address to listen on")
	flagSet.Usage = func() {
		fmt.Fprintln(flagSet.Output(), "usage: blog serve [-addr address] <directory>")
		flagSet.PrintDefaults()
	}
	if err := flagSet.Parse(args); err != nil {
		if err == flag.ErrHelp {
			return 0, nil
		}
		return errCodeInvalidArguments, nil
	}
	if flagSet.NArg() != 1 {
		flagSet.Usage()
		return errCodeInvalidArguments, nil
	}

	directory := flagSet.Arg(0)
	info, err := os.Stat(directory)
	if err != nil {
		return errCodeFailedToServe, err
	}
	if !info.IsDir() {
		return errCodeFailedToServe, fmt.Errorf("%q is not a directory", directory)
	}

	files := http.FileServer(http.Dir(directory))
	handler := http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		writer.Header().Set("Cache-Control", "no-store")
		files.ServeHTTP(writer, request)
	})

	fmt.Printf("Serving %s at http://%s/\n", directory, *address)
	if err := http.ListenAndServe(*address, handler); err != nil {
		return errCodeFailedToServe, err
	}
	return 0, nil
}
