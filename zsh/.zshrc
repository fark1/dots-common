# Fark's zshrc



export YDOTOOL_SOCKET=/tmp/.ydotool_socket

#doom emacs "doom" path
export PATH="$HOME/.emacs.d/bin:$PATH"


#rust shanenigasn

#export PKG_CONFIG_PATH=/usr/lib/pkgconfig:/usr/share/pkgconfig

# ---------------------------------------------------------------------------
# eza - modern colored/icons ls replacement
# ---------------------------------------------------------------------------
alias ls='eza -l --icons --git'
alias ll='eza -l --icons --git'
alias la='eza -la --icons --git'
alias lt='eza --tree --icons'

# ---------------------------------------------------------------------------
# History (shared + deduped across all open terminals, fish-style)
# ---------------------------------------------------------------------------
HISTFILE=~/.histfile
HISTSIZE=50000
SAVEHIST=50000

setopt SHARE_HISTORY       # sync history across all running zsh sessions live
setopt HIST_IGNORE_ALL_DUPS # drop older duplicate entries instead of keeping both
setopt HIST_IGNORE_SPACE    # don't record lines that start with a space
setopt HIST_REDUCE_BLANKS   # trim superfluous whitespace before saving

# ---------------------------------------------------------------------------
# zinit plugin manager (install if missing)
# ---------------------------------------------------------------------------
ZINIT_HOME="${XDG_DATA_HOME:-$HOME/.local/share}/zinit/zinit.git"

if [[ ! -f "$ZINIT_HOME/zinit.zsh" ]]; then
    print -P "%F{33} %F{220}Installing %F{33}zdharma-continuum/zinit%F{220} plugin manager…%f"
    command mkdir -p "$(dirname "$ZINIT_HOME")"
    command git clone https://github.com/zdharma-continuum/zinit "$ZINIT_HOME" && \
        print -P "%F{33} %F{34}Installation successful.%f%b" || \
        print -P "%F{160} The clone has failed.%f%b"
fi

source "$ZINIT_HOME/zinit.zsh"
autoload -Uz _zinit
(( ${+_comps} )) && _comps[zinit]=_zinit

# ---------------------------------------------------------------------------
# Tab completion (case-insensitive, menu-driven, like fish's completion pager)
# ---------------------------------------------------------------------------
# The following lines were added by compinstall
zstyle :compinstall filename '/home/fark/.zshrc'

autoload -Uz compinit
compinit
# End of lines added by compinstall

zstyle ':completion:*' menu select                  # arrow-key-navigable completion menu
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}' # case-insensitive matching

# ---------------------------------------------------------------------------
# Autosuggestions — fish-style inline grey suggestion from history
# ---------------------------------------------------------------------------
zinit light zsh-users/zsh-autosuggestions

ZSH_AUTOSUGGEST_STRATEGY=(history)
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=#5c6370'  # dim grey, like fish's ghost text

# ---------------------------------------------------------------------------
# Abbreviations — fish-style abbreviation expansion
# ---------------------------------------------------------------------------
zinit light olets/zsh-abbr

# ---------------------------------------------------------------------------
# Syntax highlighting — MUST be loaded last, after every other zinit plugin,
# so it can correctly wrap all the widgets the plugins above define.
# ---------------------------------------------------------------------------
zinit light zsh-users/zsh-syntax-highlighting

# ---------------------------------------------------------------------------
# Git status in the prompt (built-in vcs_info)
# ---------------------------------------------------------------------------
autoload -Uz vcs_info

zstyle ':vcs_info:git:*' check-for-changes true
zstyle ':vcs_info:git:*' stagedstr '+'    # shown when there are staged changes
zstyle ':vcs_info:git:*' unstagedstr '*'  # shown when there are unstaged changes
zstyle ':vcs_info:*' formats ' (%b%c%u)'
zstyle ':vcs_info:*' actionformats ' (%b|%a%c%u)'

precmd_vcs_info() { vcs_info }
precmd_functions+=( precmd_vcs_info )
# vcs_info_msg_0_ is empty outside a repo, so the prompt shows nothing there

# Lambda prompt
# Enable true color

setopt PROMPT_SUBST

# Lambda prompt with colors + git status
PROMPT='%{$( [[ $EUID == 0 ]] && echo "%F{#c68aee}" || echo "%F{#79c3ee}" )%} λ %f %~%F{yellow}${vcs_info_msg_0_}%f %# '

bindkey "^[[1;5C" forward-word   # Ctrl+Right
bindkey "^[[1;5D" backward-word  # Ctrl+Left
bindkey "^H" backward-kill-word  # Ctrl+Backspace

# ---------------------------------------------------------------------------
# Arrow-key history search — like fish: search history using what's already
# typed on the line, instead of just cycling through everything
# ---------------------------------------------------------------------------
autoload -Uz up-line-or-beginning-search
autoload -Uz down-line-or-beginning-search
zle -N up-line-or-beginning-search
zle -N down-line-or-beginning-search
bindkey "^[[A" up-line-or-beginning-search   # Up
bindkey "^[[B" down-line-or-beginning-search # Down
