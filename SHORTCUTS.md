# ⌨️ Neovim + tmux Shortcuts & Reference Guide

Complete keybinding reference for the **Rex / Alacritty + tmux + Neovim + fzf** setup.

| Tool              | Master Key                        |
| :---------------- | :-------------------------------- |
| **tmux Prefix**   | `Ctrl-a` _(remapped from Ctrl-b)_ |
| **Neovim Leader** | `Space`                           |

---

## 🔄 1. Seamless Navigation (tmux ↔ Neovim)

The same keys work identically in Rex panes, tmux panes **and** Neovim splits — no mode switching needed.

| Shortcut | Action               |
| :------- | :------------------- |
| `Ctrl-h` | Move focus **Left**  |
| `Ctrl-j` | Move focus **Down**  |
| `Ctrl-k` | Move focus **Up**    |
| `Ctrl-l` | Move focus **Right** |

---

### Rex

| Shortcut      | Action                                                                    |
| :------------ | :------------------------------------------------------------------------ |
| `Cmd+P`       | Fuzzy-find a file in the focused pane's directory → open in **VS Code**   |
| `Cmd+O`       | Fuzzy-find a file → open in **Neovim** (in the popup)                     |
| `Cmd+G`       | Toggle **Git Changes** (`rex-git`) floating TUI in the focused directory  |
| `Cmd+Shift+M` | Toggle the **System Monitor** (`rex-top`) floating block (needs Rex 1.1+) |

#### Git Changes (`Cmd+G` — `rex-git`)

**Navigation & View**

| Shortcut                       | Action                                                          |
| :----------------------------- | :-------------------------------------------------------------- |
| `1` – `6`                      | Jump to panel: `1` Status · `2` Files · `3` Branches · `4` Commits · `5` Stash · `6` Worktrees |
| `0` / `l` / `→`                | Focus the right-hand diff/preview panel                         |
| `h` / `←` / `Esc`              | Return from diff/preview to the previous sidebar panel          |
| `Tab` / `Shift+Tab`            | Cycle through panels `1`–`6`                                    |
| `j` / `k` / `↓` / `↑`          | Move selection (or scroll when in panel `0`)                    |
| `g` / `G`                      | Jump to top / bottom                                            |
| `Ctrl-d` / `Ctrl-u`            | Scroll preview down / up (works from any panel)                 |
| `d` / `u` / `PgDn` / `PgUp`    | Half-page scroll inside panel `0`                               |
| `r`                            | Refresh repository state                                        |
| `q` / `Cmd+G`                  | Quit / toggle closed                                            |

**Global Git Actions (panels `1`–`6`)**

| Shortcut | Action                                                                    |
| :------- | :------------------------------------------------------------------------ |
| `f`      | `git fetch --prune`                                                       |
| `p`      | `git pull --ff-only` _(on panel `5` Stash, pops selected stash)_          |
| `P`      | `git push`                                                                |
| `c`      | Commit staged changes (inline message prompt)                             |
| `s`      | Stash current changes (optional message)                                  |
| `w`      | Create a new worktree + branch (offers to open in a new Rex tab)          |
| `Ctrl-C` | Cancel a running commit, fetch, pull or push (otherwise quits)            |

**Panel-Specific Actions**

| Panel             | Shortcut          | Action                                                               |
| :---------------- | :---------------- | :------------------------------------------------------------------- |
| `[2]-Files`       | `Space` / `Enter` | Stage / unstage file, or expand / collapse folder                    |
| `[2]-Files`       | `a`               | Stage all / unstage all                                              |
| `[2]-Files`       | `d`               | Cycle diff mode: `auto` → `unstaged` → `staged` → `head`             |
| `[2]-Files`       | `x`               | Discard file changes (`y/N` confirm)                                 |
| `[3]-Branches`    | `Enter` / `Space` | Switch to selected branch                                            |
| `[3]-Branches`    | `n`               | Create & switch to a new branch                                      |
| `[3]-Branches`    | `D`               | Delete selected branch (`y/N` confirm)                               |
| `[3]-Branches`    | `y`               | Copy branch name to the clipboard                                    |
| `[4]-Commits`     | `Enter` / `l`     | Inspect selected commit diff in panel `0`                            |
| `[4]-Commits`     | `y`               | Copy short commit SHA to the clipboard                               |
| `[5]-Stash`       | `s`               | Stash current changes                                                |
| `[5]-Stash`       | `Enter` / `p`     | Pop selected stash                                                   |
| `[5]-Stash`       | `D`               | Drop selected stash (`y/N` confirm)                                  |
| `[6]-Worktrees`   | `Enter`           | Open selected worktree in a new Rex tab                              |
| `[6]-Worktrees`   | `n`               | Create a new worktree + branch (offers to open in a new Rex tab)     |
| `[6]-Worktrees`   | `D`               | Remove selected worktree (`y/N` confirm; skips current)              |
| `[6]-Worktrees`   | `y`               | Copy worktree path to the clipboard                                  |

`y` uses `pbcopy` on macOS. On Linux it uses `wl-copy`, `xclip` or `xsel` when a display is available, and otherwise sends the text to your terminal with OSC 52 (the terminal must support it).

#### System Monitor (`Cmd+Shift+M` — `rex-top`)

A native Rex block (`rex/top/`), so it needs **Rex 1.1 or later**; on older versions the shortcut does nothing. It shows CPU, memory, disk and network for this machine and for every Rex host in `rex/init.lua` that has these dotfiles installed too.

| Shortcut                      | Action                                                                                     |
| :---------------------------- | :----------------------------------------------------------------------------------------- |
| `↑` / `↓` / `k` / `j`         | Select a process (the first press selects the top row)                                     |
| `PgUp` / `PgDn` / `g` / `G`   | Move a page, or jump to the first / last process                                           |
| `←` / `→` / `h` / `l` / `Tab` | Switch to the machine before / after                                                       |
| `s` / `S`                     | Sort by the next / previous column (CPU, memory, PID, user, time, name)                    |
| `r`                           | Reverse the sort order                                                                     |
| `/`                           | Filter by name, user or PID as you type (`Enter` keeps it, `Esc` clears it)                |
| `t`                           | Tree view: parents above their children                                                    |
| `Enter`                       | Details of the selected process: command line, directory, start time                       |
| `x` / `Delete`                | Signal menu for the selected process: TERM, KILL, INT, HUP, STOP, CONT                     |
| `Space`                       | Pause / resume updates                                                                     |
| `R`                           | Retry machines that could not be reached                                                   |
| `?`                           | Show the keys                                                                              |
| `Esc`                         | Close a box, then clear the selection, then clear the filter                               |
| `q` / `Cmd+Shift+M`           | Close                                                                                      |
| Mouse                         | Click a machine, a column heading (sort) or a process (again for details); scroll the list |

---

## 🖥️ 2. tmux Sessions

### Detach & Re-attach

| Shortcut / Command            | Action                                                            |
| :---------------------------- | :---------------------------------------------------------------- |
| `Ctrl-a d`                    | **Detach** from tmux (leaves all processes running in background) |
| `tmux a`                      | **Re-attach** to last active session                              |
| `tmux a -t <name>`            | Re-attach to a **specific named** session                         |
| `tmux ls`                     | **List** all running background sessions                          |
| `tmux new -s <name>`          | Create a new named session                                        |
| `tmux kill-session -t <name>` | Kill a specific session                                           |

### Session State (tmux-resurrect)

| Shortcut        | Action                                      |
| :-------------- | :------------------------------------------ |
| `Ctrl-a Ctrl-s` | **Save** full session layout & pane state   |
| `Ctrl-a Ctrl-r` | **Restore** saved session layout on startup |

> 💡 `tmux-continuum` auto-saves every 15 minutes and auto-restores on tmux start.

---

## 🪟 3. tmux Windows & Panes

### Windows (Tabs)

| Shortcut                | Action                                                                   |
| :---------------------- | :----------------------------------------------------------------------- |
| `Ctrl-a f`              | **Tmux Sessionizer** — fuzzy-find project folder & switch/create session |
| `Ctrl-a c`              | **Create** new window (opens in current working directory)               |
| `Ctrl-a ,`              | **Rename** current window                                                |
| `Ctrl-a 1` .. `9`       | **Jump** directly to window 1–9                                          |
| `Ctrl-a n` / `Ctrl-a p` | Switch to **Next / Previous** window                                     |
| `Ctrl-a &`              | **Close** current window                                                 |

> 💡 Windows auto-rename to your current directory name (e.g. `dotfiles`, `nvim`, `api`).

### Panes (Splits)

| Shortcut   | Action                                                        |
| :--------- | :------------------------------------------------------------ |
| `Ctrl-a \` | **Split Vertically** (Left / Right) — opens in current path   |
| `Ctrl-a -` | **Split Horizontally** (Top / Bottom) — opens in current path |
| `Ctrl-a z` | **Toggle Zoom** — maximise active pane / restore              |
| `Ctrl-a x` | **Close / Kill** active pane                                  |
| `Ctrl-a H` | Resize pane **Left** by 5 units                               |
| `Ctrl-a J` | Resize pane **Down** by 5 units                               |
| `Ctrl-a K` | Resize pane **Up** by 5 units                                 |
| `Ctrl-a L` | Resize pane **Right** by 5 units                              |

### TPM Plugin Management

| Shortcut       | Action                                        |
| :------------- | :-------------------------------------------- |
| `Ctrl-a I`     | **Install** new plugins listed in `tmux.conf` |
| `Ctrl-a U`     | **Update** existing tmux plugins              |
| `Ctrl-a Alt-u` | **Remove** / clean unlisted plugins           |
| `Ctrl-a r`     | **Reload** `tmux.conf` in place               |

---

## 📋 4. Copy Mode & Clipboard

Both tmux and Neovim sync with the **OS system clipboard** (`pbcopy` on macOS / `xclip` on Linux). Over SSH, tmux falls back to an **OSC 52** escape sequence so yanks still reach the clipboard of the machine you're sitting at.

### tmux Copy Mode (Vi-style)

| Shortcut                               | Action                                                                              |
| :------------------------------------- | :---------------------------------------------------------------------------------- |
| `Ctrl-a [`                             | **Enter Copy Mode**                                                                 |
| `h` / `j` / `k` / `l`                  | Move cursor                                                                         |
| `w` / `b`                              | Move word forward / backward                                                        |
| `0` / `$`                              | Jump to start / end of line                                                         |
| `/`                                    | Search forward in scrollback                                                        |
| `v`                                    | Start **Visual Selection**                                                          |
| `y`                                    | **Yank** selection → system clipboard & exit                                        |
| `Mouse Drag`                           | Auto-yank drag selection to system clipboard                                        |
| `Ctrl-a ]`                             | Paste from tmux copy buffer                                                         |
| `Ctrl-a g`                             | **Yank git branch** of the active pane's directory → system clipboard & tmux buffer |
| `Ctrl-a y`                             | **Yank current path** of the active pane → system clipboard & tmux buffer           |
| `Cmd+V` (Mac) / `Ctrl+Shift+V` (Linux) | Paste from system clipboard anywhere                                                |

### Neovim Clipboard

- Any yank (`y`, `yy`, `yiw`, `V y`, etc.) automatically lands in the **system clipboard** (`clipboard = "unnamedplus"`).
- Paste into Neovim with `p` / `P` directly from system clipboard.

---

## ⚡ 5. Neovim Keybindings (Leader = `Space`)

### 🔭 Telescope — Fuzzy Finder

| Shortcut   | Action                                                                               |
| :--------- | :----------------------------------------------------------------------------------- |
| `Space ff` | **Find Files** in project (ignores `node_modules`, `dist`, `.git`, lock files, etc.) |
| `Space fg` | **Live Grep** — search text across all project files                                 |
| `Space fw` | **Grep word** under cursor across project                                            |
| `Space fb` | **Search Buffers** — switch between open files                                       |
| `Space fd` | **Diagnostics** — list all LSP errors/warnings                                       |
| `Space fs` | **Document Symbols** — list functions/vars in current file                           |
| `Space fS` | **Workspace Symbols** — list symbols across entire project                           |
| `Space fh` | **Help Tags** — search Neovim documentation                                          |
| `Space fk` | **Keymaps** — search all active keybindings                                          |
| `Space fc` | **Commands** — search Neovim commands                                                |

> 💡 Inside Telescope file picker: `Ctrl-y` (Insert mode) or `y` (Normal mode) copies the selected file path to clipboard.

### 🗂️ File Explorer (native `netrw`, no plugin)

A persistent left sidebar (like nvim-tree/neo-tree) — picking a file opens it in your **main window**, and the sidebar stays open.

| Shortcut  | Action                                                              |
| :-------- | :------------------------------------------------------------------ |
| `Space e` | **Toggle** tree-view file explorer sidebar (left)                   |
| `Enter`   | Open the selected file **in your main window** (sidebar stays open) |
| `%`       | **Create a new file** in your main window                           |
| `d`       | Create a new **directory**                                          |
| `-`       | Go **up** a directory                                               |

### 🧠 Code Navigation & LSP

#### Built-in LSP Defaults (Neovim 0.11+)

These keymaps work out of the box with no configuration:

| Shortcut               | Action                                        |
| :--------------------- | :-------------------------------------------- |
| `grn`                  | **Rename** symbol                             |
| `gra`                  | **Code Action** / Quick Fix (Normal & Visual) |
| `grr`                  | **Go to References**                          |
| `gri`                  | **Go to Implementation**                      |
| `gO`                   | **Document Symbols** / Table of Contents      |
| `Ctrl-S` (Insert mode) | **Signature Help**                            |

#### Custom Keymaps

| Shortcut    | Action                                         |
| :---------- | :--------------------------------------------- |
| `gd`        | **Go to Definition** (Telescope picker)        |
| `gr`        | **Go to References** (Telescope picker)        |
| `gi`        | **Go to Implementation** (Telescope picker)    |
| `gt`        | **Go to Type Definition** (Telescope picker)   |
| `K`         | **Hover Documentation** (rounded float window) |
| `Space rn`  | **Rename** symbol across entire workspace      |
| `Space ca`  | **Code Action** / Quick Fix / CSpell word fix  |
| `Space q`   | Open **Diagnostic List** in location list      |
| `gl`        | Open **Diagnostic Float** for current line     |
| `[d` / `]d` | Jump to **Previous / Next Diagnostic**         |
| `Alt + ←`   | **Jump Back** in jump list (`C-o`)             |
| `Alt + →`   | **Jump Forward** in jump list (`C-i`)          |

> 💡 LSP server configs live in native `lsp/*.lua` directory files (Neovim 0.11+ auto-discovery), no `nvim-lspconfig`. Servers/formatters/linters are installed by `dotfiles`'s `install_deps.sh` (not Mason): `pyright`, `ts_ls`, `html`, `cssls`, `tailwindcss`, `jsonls`, `yamlls`, `bashls`, `clangd`, `lua_ls`, `cspell_ls`.

### ✍️ Autocompletion (native `vim.lsp.completion`, no plugin)

| Shortcut            | Action                                                          |
| :------------------ | :-------------------------------------------------------------- |
| _(automatic)_       | Completion menu **pops up as you type** — no trigger key needed |
| `Ctrl-n` / `Ctrl-p` | Select **next / previous** completion item                      |
| `Ctrl-y`            | **Confirm** selected completion                                 |
| `Ctrl-e`            | **Dismiss / abort** completion menu                             |
| `Ctrl-x Ctrl-o`     | **Force-trigger** completion manually (rarely needed)           |

### 🧩 Snippets (built-in `vim.snippet`, 0.10+)

| Shortcut    | Action                               | Mode           |
| :---------- | :----------------------------------- | :------------- |
| `Tab`       | Jump to **next** snippet tabstop     | Insert, Select |
| `Shift-Tab` | Jump to **previous** snippet tabstop | Insert, Select |

> 💡 LSP-provided snippets expand with placeholder jumping (`$1`/`$2` tabstops) — use `Tab`/`Shift-Tab` to navigate through them.

### 📁 Code Folding (treesitter-powered, async)

| Shortcut | Action                       |
| :------- | :--------------------------- |
| `za`     | **Toggle** fold under cursor |
| `zo`     | **Open** fold under cursor   |
| `zc`     | **Close** fold under cursor  |
| `zR`     | **Open all** folds in file   |
| `zM`     | **Close all** folds in file  |

> 💡 Folding uses `vim.treesitter.foldexpr()` — folds are syntax-aware (function bodies, class blocks, etc.), not indentation-based. Starts with all folds open.

### 🔎 Inlay Hints & Toggles

| Shortcut   | Action                                                         |
| :--------- | :------------------------------------------------------------- |
| `Space ti` | Toggle **LSP inlay hints** (type annotations, parameter names) |
| `Space tb` | Toggle **inline Git blame** on current line                    |
| `Space ?`  | Show **all buffer-local keymaps** in which-key popup           |

### 🖊️ Formatting & Linting (native, no conform.nvim)

| Shortcut / Trigger               | Action                                                                                                                        |
| :------------------------------- | :---------------------------------------------------------------------------------------------------------------------------- |
| `Alt-Shift-F`                    | **Manually format** current document                                                                                          |
| _On save_                        | **Auto-format**: `lua` → `stylua` · `python` → `ruff format` · `js/ts/jsx/tsx/json/jsonc/css/html/yaml/markdown` → `prettier` |
| _On save / enter / leave insert_ | **Auto-lint**: `python` → `ruff` · `js/ts/jsx/tsx` → `eslint_d`                                                               |

### 💬 Comments (Neovim built-in, 0.10+)

| Shortcut      | Action                                     | Mode   |
| :------------ | :----------------------------------------- | :----- |
| `gcc`         | Toggle **line comment**                    | Normal |
| `gc`          | Toggle **comment** on selection            | Visual |
| `gcA`         | Add comment at **end of line**             | Normal |
| `gco` / `gcO` | Add comment **below / above** current line | Normal |

> 💡 Uses each buffer's own `commentstring` (`--` in Lua, `#` in Python/shell, `//` in JS/TS, etc).

### ✏️ Line & Selection Editing

| Shortcut | Action                                     | Mode                   |
| :------- | :----------------------------------------- | :--------------------- |
| `Alt-j`  | Move line / selection **Down**             | Normal, Insert, Visual |
| `Alt-k`  | Move line / selection **Up**               | Normal, Insert, Visual |
| `<Esc>`  | Clear **search highlights** (`nohlsearch`) | Normal                 |

> 💡 **Mac Users**: `option_as_alt = "Both"` is set in Alacritty — your Mac `Option` key acts as `Alt` for `Alt+j` / `Alt+k`.

### 🌿 Git Integration (Gitsigns & Telescope)

| Shortcut    | Action                                                      |
| :---------- | :---------------------------------------------------------- |
| `]h` / `[h` | Jump to **Next / Previous Git Hunk**                        |
| `Space hs`  | **Stage hunk** (also works on visual selection)             |
| `Space hr`  | **Reset hunk** (also works on visual selection)             |
| `Space hS`  | **Stage entire buffer**                                     |
| `Space hR`  | **Reset entire buffer**                                     |
| `Space hu`  | **Undo** last staged hunk                                   |
| `Space hp`  | **Preview hunk** in float window                            |
| `Space hi`  | **Preview hunk inline**                                     |
| `Space hb`  | **Full Git blame** for current line                         |
| `Space hy`  | **Copy commit hash** of blame for current line to clipboard |
| `Space hd`  | **Diff this** file against HEAD                             |
| `Space tb`  | **Toggle** inline Git blame on current line                 |
| `Space gc`  | **Browse Git Commits** in Telescope                         |
| `Space gb`  | **Browse Git Branches** in Telescope                        |
| `Space gs`  | **Browse Git Status** in Telescope                          |

### ⏪ Undo History (Undotree)

| Shortcut  | Action                                                       |
| :-------- | :----------------------------------------------------------- |
| `Space u` | **Toggle Undotree** — visual branch tree of all edit history |

> 💡 Undotree persists undo history **across sessions** — recover changes from days ago even after closing Neovim.

### 📝 Markdown Preview (live-preview.nvim)

| Shortcut   | Action                                                                     |
| :--------- | :------------------------------------------------------------------------- |
| `Space mp` | **Start Markdown Preview** — live browser view of the current file         |
| `Space mc` | **Close Markdown Preview** — stop the preview server                       |

> 💡 Updates as you type, with scrolling that follows Neovim. Renders Mermaid diagrams, KaTeX math, GitHub alerts (`> [!NOTE]`) and task-list checkboxes.

---

## 🖋️ 6. Vim Keybindings (standalone fallback)

A lightweight `~/.vimrc` for machines without Neovim. Leader is also `Space`.

### Quick Actions

| Shortcut  | Action                   | Mode   |
| :-------- | :----------------------- | :----- |
| `Space w` | **Save** file (`:write`) | Normal |
| `Space q` | **Quit** (`:quit`)       | Normal |
| `Space x` | **Save & Quit** (`:x`)   | Normal |

### Navigation & Scrolling

| Shortcut  | Action                                           | Mode   |
| :-------- | :----------------------------------------------- | :----- |
| `H`       | Jump to **first non-blank** character of line    | Normal |
| `L`       | Jump to **end of line**                          | Normal |
| `Ctrl-d`  | Scroll **down** half page (cursor stays centred) | Normal |
| `Ctrl-u`  | Scroll **up** half page (cursor stays centred)   | Normal |
| `n` / `N` | Next / Previous **search result** (centred)      | Normal |
| `Esc`     | Clear **search highlights**                      | Normal |

### Line & Selection Editing

| Shortcut | Action                             | Mode   |
| :------- | :--------------------------------- | :----- |
| `J`      | Move selection **Down**            | Visual |
| `K`      | Move selection **Up**              | Visual |
| `<`      | Indent **left** (keeps selection)  | Visual |
| `>`      | Indent **right** (keeps selection) | Visual |

### Command-line Shortcuts

| Shortcut | Action                            |
| :------- | :-------------------------------- |
| `Ctrl-a` | Jump to **start** of command line |
| `Ctrl-e` | Jump to **end** of command line   |

### Notable Settings

| Feature                   | Detail                                                     |
| :------------------------ | :--------------------------------------------------------- |
| **Relative Line Numbers** | `relativenumber` enabled                                   |
| **Persistent Undo**       | `undofile` in `~/.vim/undodir` — survives closing Vim      |
| **System Clipboard**      | `clipboard=unnamed` — yanks go to OS clipboard             |
| **Mouse**                 | `mouse=a` — full mouse support                             |
| **Scroll Context**        | `scrolloff=8` — always 8 lines above/below cursor          |
| **Smart Search**          | `ignorecase` + `smartcase`                                 |
| **Whitespace Indicators** | `list` + `listchars` — visible tabs, trailing spaces, nbsp |

---

## 🔍 7. Shell — fzf & Aliases

### Shell Aliases

| Command | Action                                                                   |
| :------ | :----------------------------------------------------------------------- |
| `v`     | Open Neovim (`nvim`)                                                     |
| `t`     | Open tmux                                                                |
| `ta`    | **Tmux Sessionizer** — fuzzy-find project folder & switch/create session |

### fzf Key Bindings (everywhere in the shell)

| Shortcut            | Action                                                              |
| :------------------ | :------------------------------------------------------------------ |
| `Ctrl-T`            | Fuzzy-find **files** with live preview → paste path to command line |
| `Ctrl-R`            | Fuzzy-search **command history**                                    |
| `Alt-C`             | Fuzzy-find **directory** → `cd` into it                             |
| `Ctrl-u` / `Ctrl-d` | Scroll fzf **preview pane** up / down                               |

> File and directory pickers show gitignored files (e.g. `.env`). Only paths listed in `fzf/ignore` (`.git`, `node_modules/`, `dist/`, `build/`, `target/`, `.venv/`, lock files, ...) are hidden.

### fzf Tab Completion (`**`)

| Example                      | Action                                     |
| :--------------------------- | :----------------------------------------- |
| `cd **<Tab>`                 | Fuzzy-complete a directory, then `cd`      |
| `kill **<Tab>`               | Fuzzy-pick a process to kill               |
| `v **<Tab>` / `nvim **<Tab>` | Fuzzy-complete a file, then open in Neovim |

### Shell Helper Functions

| Command        | Action                                                                                                                   |
| :------------- | :----------------------------------------------------------------------------------------------------------------------- |
| `vf`           | Fuzzy-find file(s) with live preview → open in Neovim                                                                    |
| `vf <query>`   | Same, but sta with a pre-filtered query                                                                                  |
| `fcd`          | Fuzzy-find a directory → `cd` into it                                                                                    |
| `fcd <path>`   | Same, searching under a specific `<path>`                                                                                |
| `fbr`          | Fuzzy-find a git branch (local + remote) → check it out; already checked out in another worktree? switches there instead |
| `fwt`          | Fuzzy-switch between existing git worktrees (path + branch shown)                                                        |
| `fwa`          | Fuzzy-pick a branch → create a worktree for it and `cd` in                                                               |
| `fwa <branch>` | Same, for a specific (existing or brand-new) branch                                                                      |
| `fwr`          | Fuzzy-pick a worktree (never the main one) → remove it                                                                   |
| `fwr -f`       | Same, but force-remove even with uncommitted changes                                                                     |
| `fkill`        | Fuzzy-pick process(es) → `kill -9` them                                                                                  |
| `fkill 15`     | Same, but send `SIGTERM` (`kill -15`)                                                                                    |

> 💡 **Multi-select**: In `vf` and `fkill`, press `Tab` to mark multiple items, then `Enter` to act on all.

---

## 🚀 8. Configuration Highlights & Behaviours

| Feature                       | Detail                                                                                           |
| :---------------------------- | :----------------------------------------------------------------------------------------------- |
| **macOS Option Key**          | `option_as_alt = "Both"` in Alacritty → `Alt+j`/`Alt+k` work natively                            |
| **Dynamic Window Titles**     | tmux tabs auto-rename to current directory name                                                  |
| **Cursor Shape Sync**         | Block `█` in Normal mode, Beam `│` in Insert — synced through tmux                               |
| **Unified Status Bar**        | `vim-tpipeline` embeds Neovim's (native, plugin-free) statusline directly into tmux's status bar |
| **Session Persistence**       | `tmux-continuum` auto-saves every 15 min; `tmux-resurrect` restores on start                     |
| **Clipboard Sync**            | tmux copy mode + Neovim yanks both write to OS system clipboard                                  |
| **Relative Line Numbers**     | `relativenumber = true` — jump distances shown instantly beside every line                       |
| **Scroll Context**            | `scrolloff = 8` — always 8 lines of context above/below cursor                                   |
| **Smooth Scrolling**          | `smoothscroll = true` — pixel-smooth `Ctrl-D`/`Ctrl-U` scrolling (0.10+)                         |
| **Sign Column**               | `signcolumn = "yes"` — always visible, no layout shift from diagnostics                          |
| **Persistent Undo**           | `undofile = true` — undo history survives closing Neovim                                         |
| **Smart Search**              | `ignorecase` + `smartcase` — case-insensitive unless you type a capital                          |
| **Treesitter Auto-install**   | `auto_install = true` — parsers install automatically for any new filetype                       |
| **Treesitter Folding**        | `vim.treesitter.foldexpr()` — syntax-aware async code folding (0.11+)                            |
| **LSP Inlay Hints**           | `Space ti` toggles inline type annotations & parameter names (0.10+)                             |
| **Snippet Engine**            | Built-in `vim.snippet` with `Tab`/`Shift-Tab` tabstop navigation (0.10+)                         |
| **Native LSP Config**         | Server configs in `lsp/*.lua` directory files (0.11+), no `nvim-lspconfig`                       |
| **Code Spell Check**          | `cspell_ls` LSP flags misspellings as diagnostics — fix via `Space ca`                           |
| **Spellcheck in prose**       | Spell check auto-enabled for `markdown`, `text`, `gitcommit` buffers                             |
| **`.env` → shell filetype**   | `.env`, `.env.local`, `.env.production` etc. open with `sh` syntax & LSP                         |
| **Trackpad Scroll in Neovim** | Mouse scroll wheel / trackpad moves cursor line by line in Normal mode                           |
