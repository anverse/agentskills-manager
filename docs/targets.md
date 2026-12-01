# Built-in Targets

asm knows the skill directories of the following agents out of the box. Each built-in target is named after the agent that reads its directory. Use the value in the **Target** column in `targets:` in `agentskills.yml`, or run `asm targets list`.

Source: [vercel-labs/skills](https://github.com/vercel-labs/skills#supported-agents)

| Agent | Target | Project Path |
|-------|----------|--------------|
| AiderDesk | `aider-desk` | `.aider-desk/skills/` |
| Amp, Replit, Universal | `amp`, `replit`, `universal` | `.agents/skills/` |
| Antigravity | `antigravity` | `.agents/skills/` |
| Antigravity CLI | `antigravity-cli` | `.agents/skills/` |
| AstrBot | `astrbot` | `data/skills/` |
| Autohand Code CLI | `autohand-code` | `.autohand/skills/` |
| Augment | `augment` | `.augment/skills/` |
| IBM Bob | `bob` | `.bob/skills/` |
| Claude Code | `claude-code` | `.claude/skills/` |
| OpenClaw | `openclaw` | `skills/` |
| Cline, Dexto, Kimi Code CLI, Loaf, Warp, Zed | `cline`, `dexto`, `kimi-code-cli`, `loaf`, `warp`, `zed` | `.agents/skills/` |
| CodeArts Agent | `codearts-agent` | `.codeartsdoer/skills/` |
| CodeBuddy | `codebuddy` | `.codebuddy/skills/` |
| Codemaker | `codemaker` | `.codemaker/skills/` |
| Code Studio | `codestudio` | `.codestudio/skills/` |
| Codex | `codex` | `.agents/skills/` |
| Command Code | `command-code` | `.commandcode/skills/` |
| Continue | `continue` | `.continue/skills/` |
| Cortex Code | `cortex` | `.cortex/skills/` |
| Crush | `crush` | `.crush/skills/` |
| Cursor | `cursor` | `.agents/skills/` |
| Deep Agents | `deepagents` | `.agents/skills/` |
| Devin for Terminal | `devin` | `.devin/skills/` |
| Droid | `droid` | `.factory/skills/` |
| Eve | `eve` | `agent/skills/` |
| Firebender | `firebender` | `.agents/skills/` |
| ForgeCode | `forgecode` | `.forge/skills/` |
| Gemini CLI | `gemini-cli` | `.agents/skills/` |
| GitHub Copilot | `github-copilot` | `.agents/skills/` |
| Goose | `goose` | `.goose/skills/` |
| Hermes Agent | `hermes-agent` | `.hermes/skills/` |
| inference.sh | `inference-sh` | `.inferencesh/skills/` |
| Jazz | `jazz` | `.jazz/skills/` |
| Junie | `junie` | `.junie/skills/` |
| iFlow CLI | `iflow-cli` | `.iflow/skills/` |
| Kilo Code | `kilo` | `.kilocode/skills/` |
| Kiro CLI | `kiro-cli` | `.kiro/skills/` |
| Kode | `kode` | `.kode/skills/` |
| Lingma | `lingma` | `.lingma/skills/` |
| MCPJam | `mcpjam` | `.mcpjam/skills/` |
| Mistral Vibe | `mistral-vibe` | `.vibe/skills/` |
| Moxby | `moxby` | `.moxby/skills/` |
| Mux | `mux` | `.mux/skills/` |
| OpenCode | `opencode` | `.agents/skills/` |
| OpenHands | `openhands` | `.openhands/skills/` |
| Ona | `ona` | `.ona/skills/` |
| Pi | `pi` | `.pi/skills/` |
| Qoder | `qoder` | `.qoder/skills/` |
| Qoder CN | `qoder-cn` | `.qoder/skills/` |
| Qwen Code | `qwen-code` | `.qwen/skills/` |
| Reasonix | `reasonix` | `.reasonix/skills/` |
| Rovo Dev | `rovodev` | `.rovodev/skills/` |
| Roo Code | `roo` | `.roo/skills/` |
| Tabnine CLI | `tabnine-cli` | `.tabnine/agent/skills/` |
| Terramind | `terramind` | `.terramind/skills/` |
| Tinycloud | `tinycloud` | `.tinycloud/skills/` |
| Trae | `trae` | `.trae/skills/` |
| Trae CN | `trae-cn` | `.trae/skills/` |
| Windsurf | `windsurf` | `.windsurf/skills/` |
| ZCode | `zcode` | `.zcode/skills/` |
| Zencoder, Zenflow | `zencoder`, `zenflow` | `.zencoder/skills/` |
| Neovate | `neovate` | `.neovate/skills/` |
| Pochi | `pochi` | `.pochi/skills/` |
| PromptScript | `promptscript` | `.agents/skills/` |
| AdaL | `adal` | `.adal/skills/` |

> The `default` target installs to `.agents/skills/` — the cross-agent fallback path read by most agentskills-compatible tools.
