autoload -Uz colors
colors
setopt PROMPT_SUBST

PS1='%B%{$fg[red]%}[%{$fg[yellow]%}%n%{$fg[green]%}@%{$fg[blue]%}%M %{$fg[magenta]%}%c%{$fg[red]%}]%{$reset_color%}$(git_super_status)%B$%b '

NPM_PACKAGES="$HOME/.npm-packages"
export PATH=$PATH:$HOME/bin:$NPM_PACKAGES/bin

# History Settings
# Use same history file for zsh and bash
HISTSIZE=10000000
SAVEHIST=10000000
unsetopt EXTENDED_HISTORY
setopt INC_APPEND_HISTORY
setopt SHARE_HISTORY
setopt HIST_IGNORE_DUPS

# Completions
zmodload zsh/complist
autoload -Uz compinit
zstyle ':completion:*' menu select
compinit

# Fix ssh for some terminals
export TERM=xterm-256color
export XDG_CONFIG_HOME=/home/simon/.config
export LESS=-R
export LESS_TERMCAP_mb="$(printf '%b' '[1;31m')"
export LESS_TERMCAP_md="$(printf '%b' '[1;36m')"
export LESS_TERMCAP_me="$(printf '%b' '[0m')"
export LESS_TERMCAP_so="$(printf '%b' '[01;44;33m')"
export LESS_TERMCAP_se="$(printf '%b' '[0m')"
export LESS_TERMCAP_us="$(printf '%b' '[1;32m')"
export LESS_TERMCAP_ue="$(printf '%b' '[0m')"
export EDITOR='nvim'
export MC_DISABLE_PAGER="true"
export VISUAL='nvim'
export BROWSER='firefox'
export READER='zathura'

export RCLONE_MAX_DELETE=0
export RCLONE_INTERACTIVE=true

export OPENCODE_CONFIG="$HOME/repos/private/aidots/mcp/mcp.json"

# Load grc aliases
[ -f "/etc/grc.zsh" ] && source /etc/grc.zsh

# History repeat edit
fh() { print -z $( ([ -n "$ZSH_NAME" ] && fc -l 1 || history) | sk | sed -r 's/ *[0-9]*\*? *//' | sed -r 's/\\/\\\\/g') ; }

# Window title
autoload -Uz vcs_info
precmd () {
	vcs_info
	print -Pn "\e]0;%~\a"
}
preexec () { print -Pn "\e]0;%~\a" }

# Include hidden files in autocomplete:
_comp_options+=(globdots)

# Automatic rehash
zstyle ':completion:*' rehash true

# KEYBINDINGS
# create a zkbd compatible hash;
# to add other keys to this hash, see: man 5 terminfo
typeset -g -A key

key[Home]="${terminfo[khome]}"
key[End]="${terminfo[kend]}"
key[Insert]="${terminfo[kich1]}"
key[Backspace]="${terminfo[kbs]}"
key[Delete]="${terminfo[kdch1]}"
key[Up]="${terminfo[kcuu1]}"
key[Down]="${terminfo[kcud1]}"
key[Left]="${terminfo[kcub1]}"
key[Right]="${terminfo[kcuf1]}"
key[PageUp]="${terminfo[kpp]}"
key[PageDown]="${terminfo[knp]}"
key[ShiftTab]="${terminfo[kcbt]}"

# setup key accordingly
[[ -n "${key[Home]}"      ]] && bindkey -- "${key[Home]}"      beginning-of-line
[[ -n "${key[End]}"       ]] && bindkey -- "${key[End]}"       end-of-line
[[ -n "${key[Insert]}"    ]] && bindkey -- "${key[Insert]}"    overwrite-mode
[[ -n "${key[Backspace]}" ]] && bindkey -- "${key[Backspace]}" backward-delete-char
[[ -n "${key[Delete]}"    ]] && bindkey -- "${key[Delete]}"    delete-char
[[ -n "${key[Up]}"        ]] && bindkey -- "${key[Up]}"        up-line-or-history
[[ -n "${key[Down]}"      ]] && bindkey -- "${key[Down]}"      down-line-or-history
[[ -n "${key[Left]}"      ]] && bindkey -- "${key[Left]}"      backward-char
[[ -n "${key[Right]}"     ]] && bindkey -- "${key[Right]}"     forward-char
[[ -n "${key[PageUp]}"    ]] && bindkey -- "${key[PageUp]}"    beginning-of-buffer-or-history
[[ -n "${key[PageDown]}"  ]] && bindkey -- "${key[PageDown]}"  end-of-buffer-or-history
[[ -n "${key[ShiftTab]}"  ]] && bindkey -- "${key[ShiftTab]}"  reverse-menu-complete

bindkey "^u"      backward-kill-line
bindkey "^[[1;5D" backward-word
bindkey "^[[1;5C" forward-word
bindkey "^a"      beginning-of-line
bindkey "^e"      end-of-line
bindkey "^r"      history-incremental-search-backward

# Finally, make sure the terminal is in application mode, when zle is
# active. Only then are the values from $terminfo valid.
if (( ${+terminfo[smkx]} && ${+terminfo[rmkx]} )); then
	autoload -Uz add-zle-hook-widget
	function zle_application_mode_start {
		echoti smkx
	}
	function zle_application_mode_stop {
		echoti rmkx
	}
	add-zle-hook-widget -Uz zle-line-init zle_application_mode_start
	add-zle-hook-widget -Uz zle-line-finish zle_application_mode_stop
fi

# Local plugins
[ -f "${XDG_CONFIG_HOME}/zsh/plugins/git-prompt.zsh" ] && source ${XDG_CONFIG_HOME}/zsh/plugins/git-prompt.zsh
[ -f "${XDG_CONFIG_HOME}/zsh/plugins/undistract-me.zsh" ] && source ${XDG_CONFIG_HOME}/zsh/plugins/undistract-me.zsh


if hash atuin >/dev/null 2>&1; then
  eval "$(atuin init zsh --disable-up-arrow)"
fi
if hash direnv >/dev/null 2>&1; then
  eval "$(direnv hook zsh)"
fi

function jwt-decode() {
  jq -R 'split(".") |.[0:2] | map(gsub("-"; "+") | gsub("_"; "/") | gsub("%3D"; "=") | @base64d) | map(fromjson)' <<< $1
}

# Added by Paseo
export PATH="$HOME/.local/bin:$PATH"
