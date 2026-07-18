package e2e

import (
	"fmt"
	"os"

	"github.com/anverse/agentskills-manager/internal/cli"
)

// asmMain is registered with testscript.RunMain so scripts can invoke
// `asm ...` against the in-process binary. Mirrors the behaviour of
// cmd/asm/main.go so testscript scenarios observe the same
// stdout/stderr/exit-code surface that real users see.
func asmMain() int {
	root := cli.New(os.Stdout, os.Stderr)
	if err := root.Execute(); err != nil {
		fmt.Fprintln(os.Stderr, "error:", err)
		return 1
	}
	return 0
}
