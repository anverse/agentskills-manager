// Package cli wires the cobra command tree.
package cli

import (
	"fmt"
	"io"

	"github.com/anverse/agentskills-manager/internal/buildinfo"
	"github.com/spf13/cobra"
)

// New builds the root command. stdout/stderr are injected to make the
// command tree testable; ldflag-injected version info is read from
// internal/buildinfo at call time.
func New(stdout, stderr io.Writer) *cobra.Command {
	var showVersion bool

	root := &cobra.Command{
		Use:   "asm",
		Short: "Package manager for agentskills",
		Long: `asm is a package manager for agentskills (https://agentskills.io).

Declare the skills for your project in agentskills.yml, pin them with a
lockfile, and install them reproducibly across machines and contributors.
Everything is based on git: no central registry, no proprietary hosting.`,
		SilenceUsage:  true,
		SilenceErrors: true,
		RunE: func(cmd *cobra.Command, args []string) error {
			if showVersion {
				fmt.Fprintln(cmd.OutOrStdout(), buildinfo.String())
				return nil
			}
			// No subcommand given: the skill-management commands
			// (install, add, ...) arrive in v0.1 — until then the help
			// screen is the only sensible default action.
			return cmd.Help()
		},
	}

	root.SetOut(stdout)
	root.SetErr(stderr)
	root.Flags().BoolVar(&showVersion, "version", false, "print version and exit")

	root.AddCommand(newVersionCmd())

	return root
}

func newVersionCmd() *cobra.Command {
	return &cobra.Command{
		Use:   "version",
		Short: "Print version information",
		Args:  cobra.NoArgs,
		RunE: func(cmd *cobra.Command, args []string) error {
			fmt.Fprintln(cmd.OutOrStdout(), buildinfo.String())
			return nil
		},
	}
}
