# ArcaneForge

My custom dev environment bootstrap script designed for Debian, featuring a ParrotOS-style Zsh prompt, LazyVim, Docker, and a fun color scheme.

## Quick Start

Run directly on a fresh Debian (or Ubuntu) VM:

```bash
curl -fsSL https://raw.githubusercontent.com/Frizzardsecurity/ArcaneForge/refs/heads/main/setup.sh | bash
```

> **Note:** Log out and back in after installation so your default shell (`zsh`) and `docker` group permissions take effect, and set your terminal font to **JetBrainsMono Nerd Font**.

## What Gets Installed

### Shell & Terminal Aesthetic
* **Zsh:** Configured as the default login shell with history sharing and completion menus.
* **Zsh Plugins:** `zsh-autosuggestions` and `zsh-syntax-highlighting` tuned to a Catppuccin Mocha / Arcane Mage palette (purple, mana-blue, and astral accents).
* **Starship Prompt:** Two-line ParrotOS-inspired box prompt displaying user, host, path, Git branch/status, active Python `.venv`, and Docker context.
* **Fonts & Multiplexer:** `JetBrainsMono Nerd Font` and `tmux`.

### Editor & Language Tooling (LazyVim)
* **Neovim (Latest Release):** Installed directly from upstream releases (`>= 0.11.2`) alongside `tree-sitter-cli` and `lazygit`.
* **LazyVim + Catppuccin Mocha:** Pre-configured starter with `basedpyright`, `ruff`, `sqlfluff`, `taplo`, and `hadolint` via Mason.
* **Enabled Extras:** Python, Docker, SQL, TOML, YAML, JSON, and Markdown.

### Containers, Python & CLI Utilities
* **Docker:** Official Docker Engine, CLI, Buildx, and Compose plugin.
* **Python Tooling:** `python3`, `venv`, `pip`, and Astral's `uv` for fast virtual environments.
* **Search & Build Tools:** `ripgrep` (`rg`), `fd-find` (`fd`), `fzf`, `git`, `nodejs`/`npm`, and `build-essential`.

### To Do
- Add linters and language servers for other languages.
- Add .tmux.conf. 
