
# >>> movie-hacker-terminal >>>
# Everything between these markers was added by the Movie Hacker Terminal
# setup. Delete this whole block (markers included) to fully undo it.

# Only do any of this for interactive shells.
case $- in
    *i*) ;;
      *) return ;;
esac

# User-local binaries (starship, zoxide, eza symlinks, etc.)
export PATH="$HOME/.local/bin:$PATH"

# --- Prompt & smarter navigation ---
eval "$(starship init bash)"
eval "$(zoxide init bash)"

# --- fzf: fuzzy history search (Ctrl-R) and file search (Ctrl-T) ---
[ -f /usr/share/doc/fzf/examples/key-bindings.bash ] && source /usr/share/doc/fzf/examples/key-bindings.bash
[ -f /usr/share/doc/fzf/examples/completion.bash ]   && source /usr/share/doc/fzf/examples/completion.bash

# --- Modern replacements for classic tools ---
alias ls='eza --icons --group-directories-first'
alias ll='eza -l --icons --group-directories-first --git'
alias la='eza -la --icons --group-directories-first --git'
alias lt='eza --tree --icons --level=2 --group-directories-first'
alias cat='bat --paging=never --style=plain'
alias top='btop'
alias grep='grep --color=auto'

# 'z' (zoxide) jumps to frecent directories, e.g.: z projectname
# cd still works as normal — nothing is overridden.

# --- Small helpers ---
mkcd() { mkdir -p "$1" && cd "$1" || return; }

# CPU temperature, colored by how hot the Pi is running.
piTemp() {
    local raw whole
    raw=$(vcgencmd measure_temp 2>/dev/null | grep -o '[0-9.]*')
    [ -z "$raw" ] && return
    whole=${raw%.*}
    if   [ "$whole" -ge 70 ]; then printf '\033[1;31m%s°C\033[0m' "$raw"
    elif [ "$whole" -ge 55 ]; then printf '\033[1;33m%s°C\033[0m' "$raw"
    else                            printf '\033[1;32m%s°C\033[0m' "$raw"
    fi
}

# --- Show the system banner once per SSH login, not on every sub-shell ---
if [ "$SHLVL" -eq 1 ] && [ -z "${MOVIE_HACKER_SHOWN:-}" ]; then
    export MOVIE_HACKER_SHOWN=1
    fastfetch
    printf '  \033[1;36m Temp:\033[0m %s\n\n' "$(piTemp)"
fi
# <<< movie-hacker-terminal <<<
