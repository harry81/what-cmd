<div align="center">

# what-cmd

### *Ask your terminal, not the browser.*

Turn natural language into shell commands using AI — without leaving your terminal.

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)
[![Version](https://img.shields.io/badge/version-0.1.0-green.svg)]()
[![Shell](https://img.shields.io/badge/shell-zsh-yellow.svg)]()
[![PRs Welcome](https://img.shields.io/badge/PRs-welcome-brightgreen.svg)]()

</div>

---

## What is this?

**what-cmd** is a Zsh plugin that converts your natural language descriptions into executable shell commands using LLMs. Forgot a `find` flag? Can't remember the `docker prune` syntax? Just describe what you want in plain English (or any language), and get the command instantly.

## Why use this?

- **Zero context switching** — Stay in your terminal. No more browser tabs for Stack Overflow.
- **Privacy-first** — Works with local LLMs (Ollama, LM Studio) so your queries never leave your machine.
- **Flexible** — Also supports cloud APIs (OpenAI, Anthropic Claude, Google Gemini) when you need more power.
- **Safe by design** — Commands are suggested, not executed. You always have the final say.

---

## Key Features

- **Generate Commands** (`Ctrl+X, A`) — Describe what you want, get 3-5 command suggestions via interactive fzf menu
- **Explain Commands** (`Ctrl+X, E`) — Paste a cryptic command and get a detailed breakdown of what it does
- **Multi-Provider Support** — Ollama, LM Studio, OpenAI, Anthropic Claude, Google Gemini
- **OS-Aware** — Detects your OS and suggests platform-appropriate commands
- **Interactive Selection** — Uses fzf for smooth command picking
- **Non-Destructive** — Selected commands are placed in your prompt, never auto-executed

---

## Demo

```bash
# Type a natural language description:
> find all png files larger than 10mb

# Press Ctrl+X, A → Select from suggestions:
┌──────────────────────────────────────────────────┐
│ > find . -name "*.png" -size +10M                │
│   find . -type f -name "*.png" -size +10M -print │
│   find . -iname "*.png" -size +10M               │
└──────────────────────────────────────────────────┘

# Command appears in your prompt, ready to run or edit
```

```bash
# Or explain a complex command:
> tar -czvf archive.tar.gz --exclude='*.log' /var/www

# Press Ctrl+X, E →
┌─ Command Explanation ─────────────────────────────────┐
│ tar         : Archive utility                         │
│ -c          : Create new archive                      │
│ -z          : Compress with gzip                      │
│ -v          : Verbose output                          │
│ -f          : Specify filename (archive.tar.gz)       │
│ --exclude   : Skip files matching pattern (*.log)     │
│ /var/www    : Source directory to archive             │
└───────────────────────────────────────────────────────┘
```

---

## Tech Stack

| Component | Technology |
|-----------|------------|
| Language | Zsh (5.0+) |
| HTTP Client | curl |
| JSON Parser | jq |
| Interactive UI | fzf |
| LLM Providers | Ollama, LM Studio, OpenAI, Anthropic, Google Gemini |

---

## Prerequisites

Ensure you have the following installed:

- **Zsh** 5.0 or higher
- **curl** — HTTP requests
- **jq** — JSON parsing
- **fzf** — Interactive selection

### Install Dependencies

**macOS (Homebrew):**
```bash
brew install curl jq fzf
```

**Ubuntu/Debian:**
```bash
sudo apt install curl jq fzf
```

**Arch Linux:**
```bash
sudo pacman -S curl jq fzf
```

**Fedora:**
```bash
sudo dnf install curl jq fzf
```

---

## Installation

### Option 1: Manual Installation

```bash
# Clone the repository
git clone https://github.com/your-username/what-cmd.git ~/.what-cmd

# Add to your .zshrc
echo 'source ~/.what-cmd/what-cmd.plugin.zsh' >> ~/.zshrc

# Reload your shell
source ~/.zshrc
```

### Option 2: Oh My Zsh

```bash
# Clone to Oh My Zsh custom plugins directory
git clone https://github.com/your-username/what-cmd.git ${ZSH_CUSTOM:-~/.oh-my-zsh/custom}/plugins/what-cmd

# Add to plugins array in ~/.zshrc
plugins=(... what-cmd)

# Reload
source ~/.zshrc
```

### Option 3: Zinit

```bash
# Add to your .zshrc
zinit light your-username/what-cmd
```

---

## Configuration

Configure via environment variables in your `.zshrc`:

### Select LLM Provider

```bash
# Options: local (Ollama), lmstudio, chatgpt, claude, gemini
export WHAT_CMD_MODEL=local
```

### Provider-Specific Configuration

**Ollama (Local - Default):**
```bash
export WHAT_CMD_OLLAMA_HOST=http://localhost:11434
export WHAT_CMD_OLLAMA_MODEL=llama3.2
```

**LM Studio (Local):**
```bash
export WHAT_CMD_LMSTUDIO_HOST=http://localhost:1234
export WHAT_CMD_LMSTUDIO_MODEL=your-model-name
```

**OpenAI:**
```bash
export OPENAI_API_KEY="sk-..."
export WHAT_CMD_OPENAI_MODEL=gpt-4o-mini  # Optional, defaults to gpt-4o-mini
```

**Anthropic Claude:**
```bash
export ANTHROPIC_API_KEY="sk-ant-..."
export WHAT_CMD_CLAUDE_MODEL=claude-sonnet-4-20250514  # Optional
```

**Google Gemini:**
```bash
export GEMINI_API_KEY="..."
export WHAT_CMD_GEMINI_MODEL=gemini-2.0-flash  # Optional
```

---

## Usage

### Generate Commands

1. Type a natural language description in your terminal
2. Press `Ctrl+X`, then `A`
3. Select a command from the fzf menu with arrow keys
4. Press `Enter` — the command appears in your prompt
5. Review/edit, then press `Enter` again to execute

### Explain Commands

1. Type or paste a command you want to understand
2. Press `Ctrl+X`, then `E`
3. Read the explanation in the popup
4. Press any key to dismiss and return to your prompt

### Keyboard Shortcuts

| Shortcut | Action |
|----------|--------|
| `Ctrl+X, A` | Generate commands from description |
| `Ctrl+X, E` | Explain the current command |

---

## Examples

```bash
# Docker cleanup
> remove all stopped containers and unused images
# → docker system prune -a

# Find files
> find all js files modified in the last 24 hours
# → find . -name "*.js" -mtime -1

# Git operations
> undo last commit but keep changes
# → git reset --soft HEAD~1

# Process management
> kill process running on port 3000
# → lsof -ti:3000 | xargs kill -9

# Networking
> check if port 443 is open on google.com
# → nc -zv google.com 443
```

---

## Supported LLM Providers

| Provider | Type | Model (Default) | Cost |
|----------|------|-----------------|------|
| Ollama | Local | llama3.2 | Free |
| LM Studio | Local | Configurable | Free |
| OpenAI | Cloud | gpt-4o-mini | Paid |
| Anthropic | Cloud | claude-sonnet-4-20250514 | Paid |
| Google Gemini | Cloud | gemini-2.0-flash | Paid/Free tier |

---

## Contributing

Contributions are welcome! Here's how you can help:

1. **Fork** the repository
2. **Create** a feature branch (`git checkout -b feature/amazing-feature`)
3. **Commit** your changes (`git commit -m 'Add amazing feature'`)
4. **Push** to the branch (`git push origin feature/amazing-feature`)
5. **Open** a Pull Request

### Ideas for Contribution

- Add support for more LLM providers
- Improve command explanation formatting
- Add shell history integration
- Create Bash/Fish ports
- Add unit tests

---

## Roadmap

- [x] v0.1.0 — MVP with multi-provider support
- [ ] v0.2.0 — Configuration file support, improved fzf integration
- [ ] v0.3.0 — Shell history learning, command bookmarks
- [ ] v1.0.0 — Installation script, Homebrew formula, demo GIFs

---

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.

---

<div align="center">

**Stop Googling. Start asking your terminal.**

Made with shell scripting and AI magic.

</div>
