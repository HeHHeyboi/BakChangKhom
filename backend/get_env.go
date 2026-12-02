package main

import (
	"errors"
	"fmt"
	"os"
	"strings"
)

func GetEnvVar(varName string) string {
	raw_data, err := os.ReadFile(".env")
	if errors.Is(err, os.ErrNotExist) {
		fmt.Println("'.env' file doesn't exist")
		return ""
	} else if err != nil {
		fmt.Println("Error: ", err)
		os.Exit(1)
	}

	data := string(raw_data)
	lines := strings.SplitSeq(data, "\n")
	cur_line := 0
	for line := range lines {
		cur_line += 1
		name, value, ok := strings.Cut(line, "=")
		if !ok {
			fmt.Printf("Invalid format can't find '=' at line %d", cur_line)
			continue
		}
		if value == "" {
			continue
		}
		if strings.Compare(name, varName) == 0 {
			return value
		}
	}
	fmt.Printf("Can't find Env var wit name %s\n", varName)
	return ""
}
