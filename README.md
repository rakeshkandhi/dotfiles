<p align="center">
  <h1 align="center">🚀 Dev Environment Setup</h1>
  <p align="center">
    One-command setup for a unified <strong>Rex / Alacritty + tmux + Neovim</strong> development environment on macOS and Linux — themed with Catppuccin Mocha, set in OpenMono.
  </p>
  <p align="center">
    <img src="https://img.shields.io/badge/macOS-supported-000000?style=flat-square&logo=apple&logoColor=white" alt="macOS" />
    <img src="https://img.shields.io/badge/Linux-supported-FCC624?style=flat-square&logo=linux&logoColor=black" alt="Linux" />
    <img src="https://img.shields.io/badge/theme-Catppuccin%20Mocha-b4befe?style=flat-square&logo=data:image/svg+xml;base64,PHN2ZyB4bWxucz0iaHR0cDovL3d3dy53My5vcmcvMjAwMC9zdmciIHdpZHRoPSIyNCIgaGVpZ2h0PSIyNCIgdmlld0JveD0iMCAwIDI0IDI0Ij48cGF0aCBmaWxsPSIjYjRiZWZlIiBkPSJNMTIgMkM2LjQ4IDIgMiA2LjQ4IDIgMTJzNC40OCAxMCAxMCAxMCAxMC00LjQ4IDEwLTEwUzE3LjUyIDIgMTIgMnoiLz48L3N2Zz4=&logoColor=white" alt="Catppuccin Mocha" />
    <img src="https://img.shields.io/badge/editor-Neovim-57A143?style=flat-square&logo=neovim&logoColor=white" alt="Neovim" />
    <img src="https://img.shields.io/badge/license-MIT-blue?style=flat-square" alt="License" />
  </p>
</p>

---

## ✨ What's Inside

Terminal tools that feel like one:

| Tool                                     | Role                                                              |
| :--------------------------------------- | :---------------------------------------------------------------- |
| **Rex**                                  | Terminal + multiplexer — sessions, panes, remote hosts, fzf file picker (`Cmd+P` / `Cmd+O`) |
| **[Alacritty](https://alacritty.org/)**  | GPU-accelerated terminal emulator — fast, minimal, cross-platform |
| **[tmux](https://github.com/tmux/tmux)** | Terminal multiplexer on **Linux** — sessions, windows, panes (macOS uses Rex instead) |
| **[Neovim](https://neovim.io/)**         | Hyperextensible text editor — LSP, Treesitter, Telescope          |

What makes them feel like **one tool**:

- 🎨 **Catppuccin Mocha** — identical color palette across all three configs
- 🔤 **[OpenMono](https://openmono.com)** — OpenMono in editors, OpenMono Nerd (with icons) in terminals
- 📊 **Unified Status Bar** — [vim-tpipeline](https://github.com/vimpostor/vim-tpipeline) merges Neovim's lualine into tmux's status bar
- 🧭 **Seamless Navigation** — `Ctrl-h/j/k/l` moves across Rex panes, tmux panes _and_ Neovim splits ([smart-splits.nvim](https://github.com/mrjones2014/smart-splits.nvim) + [vim-tmux-navigator](https://github.com/christoomey/vim-tmux-navigator))
- 📋 **Shared Clipboard** — yank in Neovim or tmux copy mode → system clipboard
- ⌨️ **[Shortcut Guide](SHORTCUTS.md)** — complete cheat sheet for tmux & Neovim keybindings
- 🔌 **[Extension & Plugin Architecture Guide](EXTENSIONS.md)** — detailed breakdown of installed Tmux & Neovim extensions, workflow benefits, and efficiency gains

---

## 📸 Screenshots

> _Screenshots coming soon — showing the unified terminal experience across Alacritty, tmux, and Neovim with Catppuccin Mocha._

---

## 📋 Prerequisites

Before running the installer, make sure you have:

- **git** installed
- **macOS** or **Linux** (Ubuntu/Debian, Fedora, or Arch)
- **SSH key** configured for GitHub — [guide](https://docs.github.com/en/authentication/connecting-to-github-with-ssh) _(required for cloning the Neovim config repo)_

---

## ⚡ Quick Start

```bash
git clone git@github.com:rakeshkandhi/dotfiles.git
cd dotfiles
./install.sh
```

That's it. One command installs and configures everything.

---

## 📖 Step-by-Step Installation Guide

### 1. Clone this repository

```bash
git clone git@github.com:rakeshkandhi/dotfiles.git
cd dotfiles
```

### 2. Run the installer

```bash
./install.sh
```

### 3. What each step does

The install script performs the following in order:

| Step             | Description                                                                                                                                                                                             |
| :--------------- | :------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------ |
| **OS Detection** | Auto-detects macOS or Linux distro (Ubuntu/Debian, Fedora, Arch) and selects the correct package manager                                                                                                |
| **Dependencies** | Installs core tools via `brew` / `apt` / `dnf` / `pacman`: Neovim, tmux, ripgrep, fd, lazygit, and more                                                                                                 |
| **Fonts**        | Downloads and installs **OpenMono** and **OpenMono Nerd** from the [openmono](https://github.com/anomalyco/openmono) releases                                                                         |
| **Neovim**       | Clones [`rakeshkandhi/nvim`](https://github.com/rakeshkandhi/nvim) to `~/.config/nvim` (with HTTPS fallback) — plugins are installed with Neovim's built-in `vim.pack`                                   |
| **Vim**          | Symlinks [`vim/vimrc`](vim/vimrc) to `~/.vimrc`                                                                                                                                                         |
| **tmux**         | Symlinks tmux config to `~/.config/tmux/`, installs TPM, and auto-installs plugins non-interactively                                                                                                    |
| **Alacritty**    | Installs Alacritty if missing and symlinks its config to `~/.config/alacritty/`                                                                                                                         |
| **Rex**          | Symlinks `rex/init.lua`, `rex/git.lua` and `rex/top/` into `~/.config/rex/`, and `scripts/rex-find` and `scripts/rex-git` into `~/.local/bin/`                                                          |
| **Starship**     | Installs **Starship prompt** (Linux only) and symlinks Catppuccin Mocha theme to `~/.config/starship.toml`                                                                                              |
| **Shell**        | Configures `EDITOR=nvim`, aliases (`v`, plus `t` / `ta` on Linux), and full **fzf** integration (`eval`, `vf` / `fcd` / `fbr` / `fwt` / `fwa` / `fwr` / `fkill`, `cd **` / `kill **` completion) in `~/.zshrc` / `~/.bashrc` |
| **Claude**       | Symlinks [`claude/statusline.sh`](claude/statusline.sh) to `~/.claude/statusline.sh` and sets `statusLine` in `~/.claude/settings.json` (other settings kept, old file backed up) |
| **agy**          | Symlinks [`agy/statusline.sh`](agy/statusline.sh) to `~/.gemini/antigravity-cli/statusline.sh` and sets `statusLine` in that folder's `settings.json` — same status line for the Antigravity CLI |

### 4. Post-install steps

After the script completes:

1. **Restart your terminal** (or source your shell rc file)
2. **Open Neovim** — plugins are already installed (`vim.pack`)

---

## 🔄 Step-by-Step Update Guide

Already installed? Keep everything in sync when configs change.

### 1. Navigate to this repo

```bash
cd /path/to/dotfiles
```

### 2. Run the updater

```bash
./install.sh update
```

### 3. What happens during an update

| Step              | Description                                                        |
| :---------------- | :----------------------------------------------------------------- |
| **Self-update**   | Pulls the latest changes for this repo (`git pull`)                |
| **Neovim config** | Pulls the latest Neovim config (`git pull` in `~/.config/nvim`)    |
| **TPM & Plugins** | Updates TPM and auto-updates tmux plugins via `update_plugins all` |
| **Symlinks**      | Re-verifies symlinks for tmux, Alacritty, and Vim configs          |
| **Shell & Deps**  | Re-applies shell aliases and updates dependencies if needed        |

### 4. Post-update steps

1. **Reload tmux config** — press `prefix + r` or restart tmux
2. **Open Neovim** — run `:lua vim.pack.update()` to update plugins, review the list, then `:write` to apply

---

## 🎯 Selective Install / Update

Don't need everything? Target specific components:

```bash
# Install only a specific component
./install.sh --only nvim       # Only setup Neovim
./install.sh --only vim        # Only setup Vim
./install.sh --only tmux       # Only setup tmux (Linux only)
./install.sh --only alacritty  # Only setup Alacritty
./install.sh --only rex        # Only setup Rex
./install.sh --only shell      # Only setup shell environment & aliases
./install.sh --only claude     # Only setup the Claude Code status line
./install.sh --only agy        # Only setup the Antigravity CLI (agy) status line
./install.sh --only fonts      # Only install fonts
./install.sh --only deps       # Only install dependencies

# Skip dependency installation
./install.sh --no-deps

# Exclude Alacritty installation and config porting
./install.sh --no-alacritty   # (aliases: --skip-alacritty, --exclude-alacritty)

# Exclude tmux / Rex setup
./install.sh --no-tmux        # (aliases: --skip-tmux, --exclude-tmux)
./install.sh --no-rex         # (aliases: --skip-rex, --exclude-rex)

# Exclude Vim setup
./install.sh --no-vim         # (aliases: --skip-vim, --exclude-vim)

# Exclude shell environment & aliases setup
./install.sh --no-shell       # (aliases: --skip-shell, --exclude-shell)

# Exclude the Claude Code status line
./install.sh --no-claude      # (aliases: --skip-claude, --exclude-claude)
./install.sh --no-agy         # (aliases: --skip-agy, --exclude-agy)

# Preview what would happen without making changes
./install.sh --dry-run

# Update only a specific component
./install.sh update --only nvim   # Update only Neovim config
```


---

## 🔗 Key Integrations

### Unified Status Bar — vim-tpipeline

Instead of two status bars (tmux + Neovim's lualine), **vim-tpipeline** merges them into one:

| Context           | What the status bar shows                                              |
| :---------------- | :--------------------------------------------------------------------- |
| **Inside Neovim** | tmux renders lualine content — mode, filename, diagnostics, git branch |
| **In the shell**  | tmux shows its own bar — session name, windows, git branch, clock      |

The result: a clean, single status bar that adapts to context.

### Seamless Navigation — vim-tmux-navigator

`Ctrl-h/j/k/l` moves between tmux panes **and** Neovim splits seamlessly. No mental context-switching, no different keybindings — just move in the direction you want.

```
  ┌──────────┬──────────┐
  │  Neovim  │  Neovim  │
  │  Split 1 │  Split 2 │  ← Ctrl-l / Ctrl-h between splits
  ├──────────┼──────────┤
  │  tmux    │  tmux    │  ← Ctrl-j / Ctrl-k between panes
  │  pane 3  │  pane 4  │
  └──────────┴──────────┘
```

### Shared Clipboard

Copying works everywhere, pasting works anywhere:

| Action                 | Result                                                      |
| :--------------------- | :---------------------------------------------------------- |
| Yank in Neovim (`y`)   | → system clipboard (`unnamedplus`)                          |
| Yank in tmux copy mode | → system clipboard (`pbcopy` / `xclip`, or OSC 52 over SSH) |
| `Ctrl-a g` in tmux     | → current git branch name to system clipboard               |
| `Ctrl-a y` in tmux     | → current directory path to system clipboard                |
| Paste                  | `Cmd+V` (macOS) or `Ctrl+Shift+V` (Linux)                   |

Over SSH there is no local X display, so tmux hands copied text to your terminal with an OSC 52 escape sequence and it lands on the clipboard of the machine you're sitting at. Needs a terminal that supports OSC 52 (Alacritty, kitty, WezTerm, iTerm2); the Linux virtual console does not.

### Catppuccin Mocha Theme

A consistent color palette across all three tools:

| Color     | Hex       | Usage                    |
| :-------- | :-------- | :----------------------- |
| Base      | `#1E1E2E` | Background               |
| Text      | `#CDD6F4` | Foreground text          |
| Blue      | `#89B4FA` | Keywords, links          |
| Mauve     | `#CBA6F7` | Statements, tags         |
| Green     | `#A6E3A1` | Strings, success         |
| Red       | `#F38BA8` | Errors, deletions        |
| Peach     | `#FAB387` | Numbers, warnings        |
| Surface 0 | `#313244` | UI borders, line numbers |

---

## ⌨️ Keybinding Cheatsheet

### tmux — prefix: `Ctrl-a`

| Key                | Action                           |
| :----------------- | :------------------------------- |
| `prefix + -`       | Split pane horizontally          |
| `prefix + \`       | Split pane vertically            |
| `prefix + H/J/K/L` | Resize pane in direction         |
| `prefix + r`       | Reload tmux config               |
| `prefix + I`       | Install TPM plugins              |
| `prefix + U`       | Update TPM plugins               |
| `Ctrl-h/j/k/l`     | Navigate panes (+ Neovim splits) |
| `Shift-H`          | Previous window                  |
| `Shift-L`          | Next window                      |

### fzf — shell fuzzy finder

| Key / Command  | Action                                                    |
| :------------- | :-------------------------------------------------------- |
| `Ctrl-T`       | Fuzzy-find files (with preview)                           |
| `Ctrl-R`       | Fuzzy-search command history                              |
| `Alt-C`        | Fuzzy-find a directory and `cd`                           |
| `cd **<Tab>`   | Fuzzy-complete a directory                                |
| `kill **<Tab>` | Fuzzy-pick a process to kill                              |
| `vf`           | Fuzzy-find file(s) → open in Neovim                       |
| `fcd`          | Fuzzy-find a directory and `cd`                           |
| `fbr`          | Fuzzy-find a git branch and check it out (worktree-aware) |
| `fwt`          | Fuzzy-switch between existing git worktrees               |
| `fwa`          | Create a git worktree for a branch and cd into it         |
| `fwr`          | Fuzzy-remove a git worktree                               |
| `fkill`        | Fuzzy-pick process(es) and kill                           |

File and directory pickers (`Ctrl-T`, `Alt-C`, `vf`, `fcd`, and Rex's `Cmd+P` / `Cmd+O`) ignore `.gitignore`, so files like `.env` show up. Paths listed in [`fzf/ignore`](fzf/ignore) (`.git`, `node_modules/`, `dist/`, `build/`, `target/`, `.venv/`, lock files, ...) stay hidden; edit that file to change what every picker hides.

### Neovim — leader: `Space`

| Key            | Action                         |
| :------------- | :----------------------------- |
| `Space + ff`   | Find files (Telescope)         |
| `Space + fg`   | Live grep (Telescope)          |
| `Space + fb`   | Buffers (Telescope)            |
| `Shift-H`      | Previous buffer                |
| `Shift-L`      | Next buffer                    |
| `gd`           | Go to definition               |
| `gr`           | Go to references               |
| `K`            | Hover documentation            |
| `Space + ca`   | Code action                    |
| `Space + rn`   | Rename symbol                  |
| `Ctrl-h/j/k/l` | Navigate splits (+ tmux panes) |

---

## 📁 Directory Structure

```
dotfiles/
├── install.sh              # Main installer / updater
├── README.md
├── LICENSE
├── agy/
│   ├── statusline.sh       # Antigravity CLI status line (macOS / Linux)
│   └── statusline.ps1      # Same status line for Windows PowerShell
├── alacritty/
│   └── alacritty.toml      # Alacritty configuration
├── claude/
│   ├── statusline.sh       # Claude Code status line (macOS / Linux)
│   └── statusline.ps1      # Same status line for Windows PowerShell
├── fzf/
│   └── ignore              # Paths hidden from every fzf picker (shell + Rex)
├── rex/
│   ├── init.lua            # Rex keybindings, file picker, remote hosts
│   ├── git.lua             # Cmd+G launcher for rex-git
│   └── top/                # rex-top: system monitor block (Cmd+Shift+M, Rex 1.1+)
├── starship/
│   └── starship.toml       # Catppuccin Mocha prompt theme (Linux)
├── vim/
│   └── vimrc               # Vim configuration (symlinked to ~/.vimrc)
├── tmux/
│   ├── tmux.conf           # tmux configuration
│   └── themes/
│       └── catppuccin.conf # Catppuccin Mocha for tmux
└── scripts/
    ├── detect_os.sh        # OS & distro detection
    ├── install_deps.sh     # Dependency installation
    ├── install_fonts.sh    # OpenMono font installer
    ├── setup_nvim.sh       # Neovim config setup
    ├── setup_vim.sh        # Vim config setup
    ├── setup_tmux.sh       # tmux config & TPM setup
    ├── setup_alacritty.sh  # Alacritty install & config setup
    ├── setup_rex.sh        # Rex config setup
    ├── rex-find            # fzf file picker used by Rex (Cmd+P / Cmd+O)
    ├── tmux_copy.sh        # Clipboard helper for tmux (OSC 52 + native tools)
    ├── setup_starship.sh   # Starship prompt installer (Linux)
    ├── setup_shell.sh      # Shell env, aliases, fzf integration
    ├── setup_claude.sh     # Claude Code status line setup
    ├── setup_agy.sh        # Antigravity CLI (agy) status line setup
    └── tmux_sessionizer.sh # Fuzzy project & session switcher helper (`ta` / `Ctrl-a f`)
```

---

## 📍 Config Locations After Install

| Tool      | Config Path               | Source                                                                     |
| :-------- | :------------------------ | :------------------------------------------------------------------------- |
| Alacritty | `~/.config/alacritty/`    | Symlink → this repo's `alacritty/`                                         |
| tmux      | `~/.config/tmux/`         | Symlink → this repo's `tmux/`                                              |
| Rex       | `~/.config/rex/init.lua`  | Symlink → this repo's `rex/init.lua` (also `git.lua` and the `top/` folder) |
| Neovim    | `~/.config/nvim/`         | Git clone from [`rakeshkandhi/nvim`](https://github.com/rakeshkandhi/nvim) |
| Vim       | `~/.vimrc`                | Symlink → this repo's `vim/vimrc`                                          |
| Starship  | `~/.config/starship.toml` | Symlink → this repo's `starship/starship.toml` (Linux)                     |
| Claude    | `~/.claude/statusline.sh` | Symlink → this repo's `claude/statusline.sh`; `statusLine` in `~/.claude/settings.json` |
| agy       | `~/.gemini/antigravity-cli/statusline.sh` | Symlink → this repo's `agy/statusline.sh`; `statusLine` in `~/.gemini/antigravity-cli/settings.json` |

> **Why symlinks?** Editing configs in the repo automatically updates the live config. No copying, no drift.

---

## 🤖 Claude Code Status Line

Two lines, Catppuccin Mocha colours:

```
Opus 5.5 | my-repo | main | high | 25 % T-1h23m | 12 %
███░░░░░░░25 % | 50k/200k | $1.23 | 12m 34s
```

Line 1: model · folder · git branch · effort (when thinking is on) · 5-hour limit used and time to reset · 7-day limit used.
Line 2: context bar and % · tokens used / window · session cost · session time.

**macOS / Linux** — `./install.sh --only claude`. Needs `jq` (falls back to `python3`).

**Windows** — the installer does not run there. Once:

1. Copy [`claude/statusline.ps1`](claude/statusline.ps1) to `%USERPROFILE%\.claude\statusline.ps1`.
2. In `%USERPROFILE%\.claude\settings.json` add:
   ```json
   "statusLine": {
     "type": "command",
     "command": "powershell.exe -NoProfile -File \"C:\\Users\\<you>\\.claude\\statusline.ps1\""
   }
   ```

Both scripts print the same bytes for the same input; change them together.

### Antigravity CLI (agy)

The same two lines and colours, from agy's payload. Differences from Claude Code:

- **Limit slots** — agy sends named quota buckets, not 5-hour and 7-day limits. The bucket that resets soonest fills the first slot (with its countdown), the next one the second; used % is `1 − remaining_fraction`.
- **Effort** — agy's `model.effort`, shown whenever the model has one.
- **Session time** — agy sends none, so the script counts from the first time it sees the conversation (`${XDG_RUNTIME_DIR:-/tmp}/agy-statusline/`, `%TEMP%\agy-statusline\` on Windows).

**macOS / Linux** — `./install.sh --only agy`. Needs `jq`.

**Windows** — copy [`agy/statusline.ps1`](agy/statusline.ps1) to `%USERPROFILE%\.gemini\antigravity-cli\statusline.ps1`, then in that folder's `settings.json` add:

```json
"statusLine": {
  "type": "command",
  "command": "powershell.exe -NoProfile -File \"C:\\Users\\<you>\\.gemini\\antigravity-cli\\statusline.ps1\""
}
```

`agy/statusline.sh` and `agy/statusline.ps1` print the same bytes for the same input; change them together.

---

## 🔧 Troubleshooting

<details>
<summary><strong>Colors look wrong or washed out</strong></summary>

Ensure your terminal supports true color (24-bit). Run this test:

```bash
printf "\x1b[38;2;255;100;0mTrueColor Test\x1b[0m\n"
```

If the text appears **orange**, true color is working. If not:

- Make sure you're using **Alacritty** (it supports true color out of the box)
- Verify `TERM` is set to `xterm-256color` or `alacritty`
- In tmux, check that `default-terminal` is set to `tmux-256color`

</details>

<details>
<summary><strong>Icons/glyphs not rendering (□ or ?)</strong></summary>

OpenMono Nerd must be set as your terminal font:

- **Alacritty**: This is handled automatically by the config
- **Rex (macOS)**: `setup_rex.sh` sets it; restart Rex.app to apply
- **Other terminals**: Manually set the font to `OpenMono Nerd` in your terminal's preferences
- Verify the font is installed: `fc-list | grep -i openmono` (Linux) or check Font Book (macOS)

</details>

<details>
<summary><strong>tmux plugins not working</strong></summary>

1. Make sure TPM is installed: `ls ~/.config/tmux/plugins/tpm`
2. Inside tmux, press `Ctrl-a + I` (capital I) to install plugins
3. If TPM itself is missing, re-run: `./install.sh --only tmux`

</details>

<details>
<summary><strong>Neovim plugins not installing</strong></summary>

1. Open Neovim — missing plugins are installed on startup
2. Run `:lua vim.pack.update()`, then `:write` to apply the updates
3. If issues persist, remove the plugin cache and restart:
   ```bash
   rm -rf ~/.local/share/nvim/site/pack/core
   ./install.sh --only nvim  # re-installs the plugins and rebuilds telescope-fzf-native
   ```

</details>

<details>
<summary><strong>vim-tmux-navigator not working</strong></summary>

- Ensure you're running Neovim **inside** tmux
- Verify the tmux-side navigator plugin is installed: `prefix + I`
- Check that `Ctrl-h/j/k/l` aren't intercepted by your terminal emulator

</details>

---

## 📄 License

This project is licensed under the [MIT License](LICENSE).

---

<p align="center">
  <sub>Built with ☕ by <a href="https://github.com/rakeshkandhi">rakeshkandhi</a></sub>
</p>
