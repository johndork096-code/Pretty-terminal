# Movie Hacker Terminal — for Raspberry Pi OS Lite

A fast, low-RAM terminal setup built from tools a working pentester/sysadmin
would actually keep installed: a real prompt (Starship), a real system-info
screen (fastfetch), modern coreutils replacements, and a clean tmux theme.
No Matrix rain, no rainbow gradients — four accent colors (cyan, purple,
green, red) used consistently, and only information that's actually useful.

**Files in this kit:**

| File                     | Goes to                                | Purpose                          |
|--------------------------|-----------------------------------------|-----------------------------------|
| `install.sh`             | run once                                | installs everything, with backups |
| `starship.toml`          | `~/.config/starship.toml`               | prompt config                     |
| `fastfetch-config.jsonc` | `~/.config/fastfetch/config.jsonc`      | login system-info screen          |
| `tmux.conf`              | `~/.tmux.conf`                          | tmux theme + keybinds              |
| `bashrc-block.sh`        | appended to `~/.bashrc`                 | wires everything together         |

---

## 0. One thing to do on your *local* machine first

Icons/glyphs (the little  and  symbols) are rendered by **your SSH
client**, not the Pi. If you skip this step you'll see boxes (`▯`) or `?`
instead of icons.

Install a "Nerd Font" patched font and set it as your terminal's font:

- **Recommended font:** `JetBrainsMono Nerd Font` or `FiraCode Nerd Font`
- Download: https://www.nerdfonts.com/font-downloads
- Where to set it:
  - **Windows Terminal**: Settings → Profiles → Appearance → Font face
  - **iTerm2 (macOS)**: Preferences → Profiles → Text → Font
  - **Alacritty / Kitty / WezTerm**: `font.normal.family` in their config file
  - **PuTTY**: can't render Nerd Font glyphs reliably — switch to Windows
    Terminal, or set `"icons": false`-style plain keys (see Troubleshooting)

Everything still works without this — you'll just get plain text labels
instead of icons until the font is set.

---

## 1. Install

```bash
# On the Pi:
mkdir -p ~/hacker-terminal && cd ~/hacker-terminal
# Copy/scp all 5 files from this kit into this folder, then:
chmod +x install.sh
./install.sh
source ~/.bashrc
```

If you'd rather see exactly what's happening, everything the script does is
also listed manually in section 3 below — copy/paste each block yourself.

---

## 2. What you're getting, and why

| Tool | Replaces | Why this one |
|---|---|---|
| **fastfetch** | neofetch | Neofetch is archived/unmaintained; fastfetch is a maintained, faster C rewrite — noticeably snappier on a Pi 4 |
| **starship** | default `PS1` | Single static binary, no plugins/daemons, themeable, shows git status inline |
| **eza** | `ls` | Icons, git-aware, tree view, colorized by file type |
| **bat** | `cat` | Syntax highlighting, line numbers, git diff markers in the gutter |
| **btop** | `top`/`htop` | Full-screen resource monitor with graphs; lightweight, no swap of its own |
| **zoxide** | `cd` | Learns your most-used directories, jump with `z partial-name` |
| **fzf** | manual history search | Fuzzy `Ctrl-R` history search and `Ctrl-T` file search |
| **tmux** | — | Keep sessions alive across SSH disconnects — essential for long scans/jobs |

None of these run as background services. They only execute when you type a
command or open a shell, so idle RAM usage is unaffected — this is safe on
a 2GB Pi.

---

## 3. Manual install (if you don't want to run install.sh blindly)

### 3a. apt packages
```bash
sudo apt update
sudo apt install -y git tmux btop bat fd-find ripgrep fzf libraspberrypi-bin
```
Debian renames two of these to avoid clashing with unrelated packages:
`bat` installs as `batcat`, `fd-find` installs as `fdfind`. Symlink the
expected names:
```bash
mkdir -p ~/.local/bin
ln -sf "$(command -v batcat)" ~/.local/bin/bat
ln -sf "$(command -v fdfind)" ~/.local/bin/fd
```

### 3b. eza (its own apt repo — not in Debian's default repos)
```bash
sudo mkdir -p /etc/apt/keyrings
wget -qO- https://raw.githubusercontent.com/eza-community/eza/main/deb.asc | sudo gpg --dearmor -o /etc/apt/keyrings/gierens.gpg
echo "deb [signed-by=/etc/apt/keyrings/gierens.gpg] http://deb.gierens.de stable main" | sudo tee /etc/apt/sources.list.d/gierens.list
sudo chmod 644 /etc/apt/keyrings/gierens.gpg /etc/apt/sources.list.d/gierens.list
sudo apt update && sudo apt install -y eza
```

### 3c. fastfetch (GitHub release, arm64/.deb)
```bash
FASTFETCH_URL=$(curl -s https://api.github.com/repos/fastfetch-cli/fastfetch/releases/latest \
  | grep "browser_download_url.*aarch64.*\.deb\"" | cut -d '"' -f 4 | head -n1)
wget -qO /tmp/fastfetch.deb "$FASTFETCH_URL"
sudo apt install -y /tmp/fastfetch.deb
```

### 3d. Starship (official installer)
```bash
curl -sS https://starship.rs/install.sh | sh
```

### 3e. zoxide (official installer)
```bash
curl -sS https://raw.githubusercontent.com/ajeetdsouza/zoxide/main/install.sh | bash
```

### 3f. Config files
```bash
mkdir -p ~/.config/fastfetch
cp starship.toml ~/.config/starship.toml
cp fastfetch-config.jsonc ~/.config/fastfetch/config.jsonc
cp tmux.conf ~/.tmux.conf
cat bashrc-block.sh >> ~/.bashrc
source ~/.bashrc
```

---

## 4. What each config actually does

### `starship.toml`
- `palette` / `[palettes.hacker]` — defines the four colors used everywhere
  (cyan, purple, green, red) so the theme is edited in one place.
- `format` — the actual layout: username → hostname (SSH only) → directory
  → git branch/status → job count → memory warning → command duration → clock
  → prompt character on its own line.
- `[hostname]` has `ssh_only = true` — the hostname segment is **hidden**
  when you're on a local shell and only appears when you're connected
  remotely, which is the situation where knowing the host actually matters.
- `[git_branch]` / `[git_status]` — shows branch name and a compact status
  (`!` modified, `+` staged, `?` untracked, `⇡`/`⇣` ahead/behind) instead of
  running `git status` manually.
- `[memory_usage]` has `threshold = 70` — it's invisible unless RAM usage
  is actually a concern, so it doesn't clutter a normal prompt.
- The block of `disabled = true` entries at the bottom turns off Starship's
  language/cloud-provider modules (Node, Python, Docker, AWS, etc.) so the
  prompt doesn't sprout extra segments the moment you `cd` into a repo.

### `fastfetch-config.jsonc`
- `"logo": {"type": "auto"}` — detects Raspberry Pi OS from `/etc/os-release`
  and draws its ASCII logo automatically; no image files, no extra fonts.
- `"modules"` — the exact list of info lines shown at login: OS, board,
  kernel, uptime, package count, shell, CPU, memory, disk, and local IP.
  Nothing else. Reorder or delete lines here to change what's shown.
- `"display.color"` ties the key labels and title into the same cyan/magenta
  palette as the prompt.

### `tmux.conf`
- Remaps the prefix key to `Ctrl-a` (easier to reach than the default
  `Ctrl-b`), turns on mouse support (click panes, drag borders, scroll),
  and adds `|`/`-` for intuitive pane splits that open in the current
  directory.
- Status bar: session name (left) in cyan, date/clock (right) in
  purple/green, active window highlighted in green. `status-interval 5`
  keeps redraws infrequent to save cycles.
- No plugin manager (tpm) — deliberately, since plugins mean extra
  background processes, which isn't worth it on a 2GB Pi for a cosmetic gain.

### `bashrc-block.sh`
- Wrapped in `# >>> movie-hacker-terminal >>>` / `# <<< ... <<<` markers so
  it's trivial to find and remove later.
- `case $- in *i*) ;; *) return;; esac` — skips all of this for
  non-interactive shells (scripts, cron, `scp`), so it can't slow down or
  break anything that isn't an actual terminal session.
- Initializes Starship and zoxide, wires up fzf's key bindings, sets the
  modern-tool aliases (`ls`→`eza`, `cat`→`bat`, `top`→`btop`), and defines
  `piTemp()` for a colorized CPU-temperature reading via `vcgencmd`.
- The `SHLVL -eq 1` check means fastfetch runs **once**, on your actual
  login shell — not every time you open a new pane in tmux or spawn a
  subshell, which is what makes neofetch/fastfetch annoying by default.

---

## 5. Undo

**Everything at once:**
```bash
# Remove the bashrc block (the markers make this a single sed command):
sed -i '/# >>> movie-hacker-terminal >>>/,/# <<< movie-hacker-terminal <<</d' ~/.bashrc

# Remove the deployed configs:
rm -f ~/.config/starship.toml ~/.config/fastfetch/config.jsonc ~/.tmux.conf

# Restore your pre-install backup (path was printed at the end of install.sh,
# and also saved here):
cat ~/.terminal-setup-last-backup
```
Then `source ~/.bashrc` or reconnect.

**Remove individual pieces**, if you like some parts but not others:

| To remove | Command |
|---|---|
| Starship prompt | delete the `eval "$(starship init bash)"` line from `~/.bashrc` |
| fastfetch on login | delete the `if [ "$SHLVL" -eq 1 ]...fi` block |
| eza/bat/btop aliases | delete the `alias ls=...` / `cat=...` / `top=...` lines |
| zoxide | delete `eval "$(zoxide init bash)"` |
| tmux theme | `rm ~/.tmux.conf` (tmux falls back to defaults) |
| a package entirely | `sudo apt remove --purge <package>` (or `rm` the binary for ones installed via curl scripts, e.g. `rm ~/.local/bin/starship`) |

Nothing here touches `/etc`, system services, or anything outside your home
directory except the two apt repo files added for eza
(`/etc/apt/sources.list.d/gierens.list` and the matching keyring), which
`sudo apt remove eza` plus `sudo rm /etc/apt/sources.list.d/gierens.list
/etc/apt/keyrings/gierens.gpg` will clean up.

---

## 6. Troubleshooting

- **Icons show as boxes/question marks** → your local terminal font isn't a
  Nerd Font. See section 0.
- **fastfetch shows the wrong/no logo** → it reads `/etc/os-release`; on
  very old Raspberry Pi OS images this file may be missing `ID=raspbian`.
  Force it with `"logo": {"type": "raspbian"}` in the jsonc file.
- **Temperature shows nothing** → `vcgencmd` only works on genuine
  Raspberry Pi hardware/firmware; confirm with `vcgencmd measure_temp` directly.
- **`bat`/`fd` not found after install** → the symlinks in `~/.local/bin`
  need that directory on your `PATH`; the bashrc block already adds it, but
  run `source ~/.bashrc` after install.
- **Prompt looks unstyled/plain over PuTTY** → PuTTY's default font doesn't
  support Nerd Font glyphs well. Either switch terminal apps, or replace the
  icon glyphs in `starship.toml`/`fastfetch-config.jsonc` with plain text
  labels (e.g. change `"key": " CPU"` to `"key": "CPU"`).

---

## 7. Optional extras (not installed by default, but worth knowing about)

- **lazygit** — full git TUI, useful if you manage several repos on the Pi.
  Not in apt; grab the arm64 binary from its GitHub releases.
- **ncdu** — interactive disk-usage explorer (`sudo apt install ncdu`), handy
  for tracking down what's filling the SD card.
- **tldr** — short example-based man pages (`sudo apt install tldr` or
  `pip install tldr`), faster than `man` when you just need a syntax reminder.

These are left out of the main install to keep the base setup tight — add
them individually if you want them.
