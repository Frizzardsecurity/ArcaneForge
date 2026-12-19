#!/usr/bin/env bash
set -euo pipefail

# ==============================================================================
# ArcaneForge — Custom Dev Environment Setup Script (Debian / Ubuntu)
# ==============================================================================

PURPLE='\033[0;35m'
CYAN='\033[0;36m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
RED='\033[0;31m'
BOLD='\033[1m'
NC='\033[0m'

step()    { echo -e "\n${PURPLE}${BOLD}==>${NC} ${BOLD}$1${NC}"; }
info()    { echo -e "  ${CYAN}•${NC} $1"; }
success() { echo -e "  ${GREEN}✔${NC} $1"; }
warn()    { echo -e "  ${YELLOW}▲${NC} $1"; }
error()   { echo -e "\n${RED}✖ ERROR:${NC} $1" >&2; exit 1; }

spin() {
    local msg="$1"
    shift
    local frames=('⠋' '⠙' '⠹' '⠸' '⠼' '⠴' '⠦' '⠧' '⠇' '⠏')
    local log_file
    log_file=$(mktemp)

    "$@" >"$log_file" 2>&1 &
    local pid=$!
    local i=0

    tput civis 2>/dev/null || true
    while kill -0 "$pid" 2>/dev/null; do
        printf "\r  ${PURPLE}%s${NC} %s..." "${frames[$i]}" "$msg"
        i=$(( (i + 1) % ${#frames[@]} ))
        sleep 0.08
    done

    tput cnorm 2>/dev/null || true
    if wait "$pid"; then
        printf "\r  ${GREEN}✔${NC} %s\n" "$msg"
        rm -f "$log_file"
    else
        printf "\r  ${RED}✖${NC} %s\n" "$msg"
        cat "$log_file" >&2
        rm -f "$log_file"
        return 1
    fi
}

clear
echo -e "${PURPLE}${BOLD}"
echo "  ╔══════════════════════════════════════════════════════════╗"
echo "  ║         ArcaneForge — Dev Environment Bootstrap          ║"
echo "  ╚══════════════════════════════════════════════════════════╝"
echo -e "${NC}"

# Cache sudo credentials upfront so background spinner steps never block for a password
sudo -v

# 1. Verify Debian/Ubuntu OS
step "Verifying operating system..."
if [[ -f /etc/os-release ]]; then
    . /etc/os-release
    OS_ID="${ID:-unknown}"
    OS_LIKE="${ID_LIKE:-}"
else
    error "Cannot detect OS (/etc/os-release not found)."
fi

if [[ "$OS_ID" != "debian" && "$OS_ID" != "ubuntu" && "$OS_LIKE" != *"debian"* ]]; then
    error "ArcaneForge supports Debian and Ubuntu (detected: $OS_ID)."
fi
success "Detected $PRETTY_NAME"

# 2. Install Core System Packages, Vim, Zsh & Plugins
step "Installing Vim, Zsh, build tools, and utilities..."
spin "Updating apt package index" sudo apt-get update -y
spin "Installing core CLI packages, Vim, and Zsh plugins" sudo apt-get install -y \
    vim zsh zsh-autosuggestions zsh-syntax-highlighting \
    git curl wget unzip tar ca-certificates gnupg \
    build-essential ripgrep fd-find fzf nodejs npm \
    python3 python3-pip python3-venv fontconfig tmux

mkdir -p "$HOME/.local/bin"
if command -v fdfind >/dev/null && ! command -v fd >/dev/null; then
    ln -sf "$(command -v fdfind)" "$HOME/.local/bin/fd"
    info "Linked fdfind -> ~/.local/bin/fd"
fi
sudo update-alternatives --set editor /usr/bin/vim.basic
success "Set Vim as default system editor."

# 3. Fetch ArcaneForge Tmux Configuration
step "Installing ArcaneForge tmux configuration..."
if [[ -f "$HOME/.tmux.conf" ]]; then
    cp "$HOME/.tmux.conf" "$HOME/.tmux.conf.bak.$(date +%Y%m%d_%H%M%S)"
    warn "Backed up existing ~/.tmux.conf"
fi
spin "Downloading ~/.tmux.conf from Frizzardsecurity/ArcaneForge" \
    curl -4 -fsSL "https://raw.githubusercontent.com/Frizzardsecurity/ArcaneForge/refs/heads/main/.tmux.conf" -o "$HOME/.tmux.conf"

# 4. Install Official Docker Engine
step "Installing official Docker Engine & Compose plugin..."
if ! command -v docker >/dev/null; then
    sudo install -m 0755 -d /etc/apt/keyrings
    curl -4 -fsSL "https://download.docker.com/linux/${OS_ID}/gpg" | sudo gpg --dearmor -o /etc/apt/keyrings/docker.gpg
    sudo chmod a+r /etc/apt/keyrings/docker.gpg
    echo \
      "deb [arch=$(dpkg --print-architecture) signed-by=/etc/apt/keyrings/docker.gpg] https://download.docker.com/linux/${OS_ID} \
      $(. /etc/os-release && echo "$VERSION_CODENAME") stable" | \
      sudo tee /etc/apt/sources.list.d/docker.list > /dev/null
    spin "Updating apt index for Docker repository" sudo apt-get update -y
    spin "Installing Docker Engine, CLI, and Compose plugin" sudo apt-get install -y \
        docker-ce docker-ce-cli containerd.io docker-buildx-plugin docker-compose-plugin
    sudo usermod -aG docker "$USER"
    success "Added $USER to docker group."
else
    success "Docker already installed."
fi

# 5. Install Astral uv (Fast Python Env & Package Manager)
step "Installing uv for fast Python virtualenvs..."
if ! command -v uv >/dev/null; then
    spin "Installing Astral uv" bash -c "curl -4 -LsSf https://astral.sh/uv/install.sh | sh"
else
    success "uv already installed."
fi

# 6. Install Starship Prompt & Configure ParrotOS + Arcane Mage Theme
step "Configuring Starship prompt (ParrotOS layout + Arcane Mage palette)..."
if ! command -v starship >/dev/null; then
    spin "Installing Starship prompt" bash -c "curl -4 -sS https://starship.rs/install.sh | sh -s -- -y"
fi

mkdir -p "$HOME/.config"
cat << 'EOF' > "$HOME/.config/starship.toml"
# ParrotOS-inspired two-line box prompt in Catppuccin Mocha / Arcane Mage colors
add_newline = true

format = '''
[┌─\[](bold #89b4fa)$username[@](bold #cdd6f4)$hostname[\]](bold #89b4fa)$directory$git_branch$git_status$python$docker_context
[└─╼ ](bold #89b4fa)'''

[username]
show_always = true
style_user = "bold #74c7ec"
style_root = "bold #ff5555"
format = "[$user]($style)"

[hostname]
ssh_only = false
style = "bold #74c7ec"
format = "[$hostname]($style)"

[directory]
style = "bold #74c7ec"
truncation_length = 4
truncate_to_repo = false
format = '[─\[](bold #89b4fa)[$path]($style)[\]](bold #89b4fa)'

[git_branch]
symbol = " "
style = "bold #a6e3a1"
format = '[─\[](bold #89b4fa)[$symbol$branch]($style)[\]](bold #89b4fa)'

[git_status]
style = "bold #f9e2af"
format = "([$all_status$ahead_behind]($style))"

[python]
symbol = " "
style = "bold #cba6f7"
format = '[─\[](bold #89b4fa)[${symbol}${pyenv_prefix}(${version} )(\($virtualenv\))]($style)[\]](bold #89b4fa)'

[docker_context]
symbol = " "
style = "bold #89b4fa"
format = '[─\[](bold #89b4fa)[$symbol$context]($style)[\]](bold #89b4fa)'
EOF
success "Created ~/.config/starship.toml"

# 7. Write ~/.zshrc with Arcane Syntax Highlighting & Aliases
step "Configuring ~/.zshrc for $USER and root..."
if [[ -f "$HOME/.zshrc" ]]; then
    cp "$HOME/.zshrc" "$HOME/.zshrc.bak.$(date +%Y%m%d_%H%M%S)"
fi

cat << 'EOF' > "$HOME/.zshrc"
# --- PATH & Default Editors ---
export PATH="$HOME/.local/bin:/usr/local/bin:$PATH"
export EDITOR="vim"
export VISUAL="vim"

# --- History ---
HISTFILE="$HOME/.zsh_history"
HISTSIZE=10000
SAVEHIST=10000
setopt APPEND_HISTORY
setopt SHARE_HISTORY
setopt HIST_IGNORE_DUPS
setopt HIST_IGNORE_SPACE

# --- Completion ---
autoload -Uz compinit
compinit
zstyle ':completion:*' menu select
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'

# --- Keybindings (Emacs/Standard + Word Jump) ---
bindkey -e
bindkey '^[[1;5C' forward-word
bindkey '^[[1;5D' backward-word

# --- ParrotOS-style Zsh Plugins & Arcane Syntax Colors ---
if [[ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ]]; then
    source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
    ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#6c7086'
fi

if [[ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ]]; then
    source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
    ZSH_HIGHLIGHT_STYLES[command]='fg=#74c7ec,bold'
    ZSH_HIGHLIGHT_STYLES[builtin]='fg=#cba6f7,bold'
    ZSH_HIGHLIGHT_STYLES[alias]='fg=#a6e3a1,bold'
    ZSH_HIGHLIGHT_STYLES[path]='fg=#89b4fa,underline'
    ZSH_HIGHLIGHT_STYLES[single-quoted-argument]='fg=#f9e2af'
    ZSH_HIGHLIGHT_STYLES[double-quoted-argument]='fg=#f9e2af'
    ZSH_HIGHLIGHT_STYLES[unknown-token]='fg=#f38ba8,bold'
fi

# --- Quality-of-Life Aliases ---
alias ll='ls -lah --color=auto'
alias gs='git status -sb'
alias dc='docker compose'
alias dps='docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"'
alias v='nvim'
alias ta='tmux attach || tmux new -s main'

# --- Initialize Starship Prompt ---
eval "$(starship init zsh)"
EOF

# Mirror Zsh & Starship config to /root so `sudo su -` / `sudo -i` gets the red root prompt
sudo mkdir -p /root/.config
sudo cp "$HOME/.config/starship.toml" /root/.config/starship.toml
sudo cp "$HOME/.zshrc" /root/.zshrc
sudo chsh -s "$(which zsh)" root
success "Configured ~/.zshrc and mirrored prompt to root"

# Set Zsh as default shell for current user
if [[ "$SHELL" != "$(which zsh)" ]]; then
    sudo chsh -s "$(which zsh)" "$USER"
    success "Changed default login shell to Zsh for $USER"
fi

# 8. Install Latest Neovim, lazygit, tree-sitter-cli & Nerd Font
step "Installing latest Neovim (>= 0.11.2), lazygit, tree-sitter-cli, and Nerd Font..."
ARCH=$(uname -m)
if [[ "$ARCH" == "x86_64" ]]; then
    NVIM_ARCH="nvim-linux-x86_64"
    LG_ARCH="x86_64"
else
    NVIM_ARCH="nvim-linux-arm64"
    LG_ARCH="arm64"
fi

spin "Downloading latest Neovim release" \
    curl -4 -fLo "/tmp/${NVIM_ARCH}.tar.gz" "https://github.com/neovim/neovim/releases/latest/download/${NVIM_ARCH}.tar.gz"
sudo rm -rf /opt/nvim
sudo mkdir -p /opt/nvim
sudo tar -C /opt/nvim --strip-components=1 -xzf "/tmp/${NVIM_ARCH}.tar.gz"
sudo ln -sf /opt/nvim/bin/nvim /usr/local/bin/nvim
rm -f "/tmp/${NVIM_ARCH}.tar.gz"
success "Installed $(nvim --version | head -n1)"

LG_VER=$(curl -4 -s "https://api.github.com/repos/jesseduffield/lazygit/releases/latest" | grep -Po '"tag_name": *"v\K[^"]*')
spin "Downloading lazygit v${LG_VER}" \
    curl -4 -fLo /tmp/lazygit.tar.gz "https://github.com/jesseduffield/lazygit/releases/download/v${LG_VER}/lazygit_${LG_VER}_Linux_${LG_ARCH}.tar.gz"
sudo tar -C /usr/local/bin -xzf /tmp/lazygit.tar.gz lazygit
rm -f /tmp/lazygit.tar.gz
success "Installed lazygit v${LG_VER}"

spin "Installing tree-sitter-cli" sudo npm install -g tree-sitter-cli

FONT_DIR="/usr/local/share/fonts/JetBrainsMonoNerd"
sudo mkdir -p "$FONT_DIR"
spin "Downloading JetBrainsMono Nerd Font" \
    curl -4 -fLo /tmp/JetBrainsMono.zip "https://github.com/ryanoasis/nerd-fonts/releases/latest/download/JetBrainsMono.zip"
sudo unzip -oq /tmp/JetBrainsMono.zip -d "$FONT_DIR"
rm -f /tmp/JetBrainsMono.zip
sudo fc-cache -f >/dev/null 2>&1 || true
success "Installed JetBrainsMono Nerd Font system-wide"

# 9. Install & Configure LazyVim
step "Installing LazyVim and language extras..."
TIMESTAMP=$(date +%Y%m%d_%H%M%S)
for dir in "$HOME/.config/nvim" "$HOME/.local/share/nvim" "$HOME/.local/state/nvim" "$HOME/.cache/nvim"; do
    if [[ -e "$dir" ]]; then
        mv "$dir" "${dir}.bak.${TIMESTAMP}"
        warn "Backed up $dir -> ${dir}.bak.${TIMESTAMP}"
    fi
done

spin "Cloning LazyVim starter template" \
    git -c http.lowSpeedLimit=1000 -c http.lowSpeedTime=15 clone -4 --depth 1 https://github.com/LazyVim/starter "$HOME/.config/nvim"
rm -rf "$HOME/.config/nvim/.git"

cat << 'EOF' > "$HOME/.config/nvim/lazyvim.json"
{
  "extras": [
    "lazyvim.plugins.extras.lang.docker",
    "lazyvim.plugins.extras.lang.json",
    "lazyvim.plugins.extras.lang.markdown",
    "lazyvim.plugins.extras.lang.python",
    "lazyvim.plugins.extras.lang.sql",
    "lazyvim.plugins.extras.lang.toml",
    "lazyvim.plugins.extras.lang.yaml"
  ],
  "news": {
    "NEWS.md": "10960"
  },
  "version": 8
}
EOF

cat << 'EOF' > "$HOME/.config/nvim/lua/plugins/theme.lua"
return {
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "catppuccin-mocha",
    },
  },
  {
    "catppuccin/nvim",
    name = "catppuccin",
    opts = {
      flavour = "mocha",
      transparent_background = false,
    },
  },
  {
    "folke/which-key.nvim",
    opts = {
      preset = "classic",
    },
  },
  {
    "mason-org/mason.nvim",
    opts = {
      ensure_installed = {
        "basedpyright",
        "ruff",
        "sqlfluff",
        "taplo",
        "hadolint",
      },
    },
  },
}
EOF

spin "Syncing LazyVim plugins & extras" nvim --headless "+Lazy! sync" +qa

# 10. Install Catppuccin Mocha Desktop Theme, Cursors & Papirus Icons
step "Installing Catppuccin Mocha desktop themes, cursors, and Papirus icons..."
spin "Installing Papirus icon theme & GTK Murrine engine" sudo apt-get install -y papirus-icon-theme gtk2-engines-murrine

sudo mkdir -p /usr/share/themes /usr/share/icons

# Catppuccin Mocha GTK + XFWM4 Themes (Mauve & Blue variants - v1.0.3)
for variant in mauve blue; do
    THEME_ZIP="/tmp/catppuccin-mocha-${variant}.zip"
    spin "Downloading Catppuccin Mocha ${variant} GTK/XFWM4 theme" \
        curl -4 -fLo "$THEME_ZIP" "https://github.com/catppuccin/gtk/releases/download/v1.0.3/catppuccin-mocha-${variant}-standard+default.zip"
    sudo unzip -oq "$THEME_ZIP" -d /usr/share/themes/
    rm -f "$THEME_ZIP"
done

# Catppuccin Mocha Cursors (Mauve & Blue variants - v2.0.0)
for variant in mauve blue; do
    CURSOR_ZIP="/tmp/catppuccin-mocha-${variant}-cursors.zip"
    spin "Downloading Catppuccin Mocha ${variant} cursors" \
        curl -4 -fLo "$CURSOR_ZIP" "https://github.com/catppuccin/cursors/releases/download/v2.0.0/catppuccin-mocha-${variant}-cursors.zip"
    sudo unzip -oq "$CURSOR_ZIP" -d /usr/share/icons/
    rm -f "$CURSOR_ZIP"
done

# Auto-apply theme in XFCE if running inside an XFCE desktop session
if command -v xfconf-query >/dev/null && [[ -n "${DISPLAY:-}" ]]; then
    xfconf-query -c xsettings -p /Net/ThemeName -s "catppuccin-mocha-mauve-standard+default" 2>/dev/null || true
    xfconf-query -c xsettings -p /Net/IconThemeName -s "Papirus-Dark" 2>/dev/null || true
    xfconf-query -c xsettings -p /Gtk/CursorThemeName -s "catppuccin-mocha-mauve-cursors" 2>/dev/null || true
    xfconf-query -c xfwm4 -p /general/theme -s "catppuccin-mocha-mauve-standard+default" 2>/dev/null || true
    success "Applied Catppuccin Mocha Mauve & Papirus-Dark to XFCE"
fi

echo -e "\n${GREEN}${BOLD}╔══════════════════════════════════════════════════════════════╗"
echo -e "║  ✔ ArcaneForge Dev Environment Setup Complete!               ║"
echo -e "╚══════════════════════════════════════════════════════════════╝${NC}"
echo -e "  ${BOLD}What's ready:${NC}"
echo -e "  • ${PURPLE}Zsh + Starship${NC}: ParrotOS two-line layout in Arcane Mage colors (including root)"
echo -e "  • ${CYAN}Tmux${NC}: Pre-configured with Ctrl+b prefix & Arcane Mage status bar"
echo -e "  • ${CYAN}Docker + uv${NC}: Container engine & fast Python environment manager"
echo -e "  • ${GREEN}LazyVim & Vim${NC}: Vim as default editor; 'v' / 'nvim' for LazyVim"
echo -e "  • ${PURPLE}Desktop Theme${NC}: Catppuccin Mocha (Mauve & Blue) + Papirus-Dark icons"
echo -e "\n  ${YELLOW}${BOLD}Important:${NC} Log out and log back in (or reboot) so your new ${PURPLE}Zsh${NC} shell"
echo -e "  and ${CYAN}docker${NC} group permissions take effect, and set your font to"
echo -e "  ${CYAN}JetBrainsMono Nerd Font Regular in terminal preferences${NC}.\n"
