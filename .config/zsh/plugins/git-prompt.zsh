# Git segment for PS1: one `git status` per prompt, parsed in pure zsh.
# Use ${_git_prompt} in PS1 (needs PROMPT_SUBST).

function _git_prompt_update() {
  _git_prompt=
  local out
  out=$(git status --porcelain=v2 --branch --show-stash 2>/dev/null) || return

  local line oid branch
  local -a ab
  local -i ahead behind staged conflicts changed untracked stashed
  for line in "${(@f)out}"; do
    case $line in
      '# branch.oid '*)  oid=${line#'# branch.oid '} ;;
      '# branch.head '*) branch=${line#'# branch.head '} ;;
      '# branch.ab '*)   ab=(${=line}); ahead=${ab[3]#+}; behind=${ab[4]#-} ;;
      '# stash '*)       stashed=${line#'# stash '} ;;
      [12]' '*)          # "1 XY ...": X = index, Y = worktree, '.' = unchanged
                         [[ $line[3] != . ]] && (( ++staged ))
                         [[ $line[4] != . ]] && (( ++changed )) ;;
      'u '*)             (( ++conflicts )) ;;
      '? '*)             (( ++untracked )) ;;
    esac
  done
  if [[ $branch == '(detached)' ]]; then
    branch=$(git describe --tags --exact-match 2>/dev/null) || branch=${oid[1,7]}
  fi

  local r="%{$reset_color%}"
  local s=$ZSH_THEME_GIT_PROMPT_PREFIX$ZSH_THEME_GIT_PROMPT_BRANCH${branch//\%/%%}$r
  (( behind ))    && s+=$ZSH_THEME_GIT_PROMPT_BEHIND$behind$r
  (( ahead ))     && s+=$ZSH_THEME_GIT_PROMPT_AHEAD$ahead$r
  s+=$ZSH_THEME_GIT_PROMPT_SEPARATOR
  (( staged ))    && s+=$ZSH_THEME_GIT_PROMPT_STAGED$staged$r
  (( conflicts )) && s+=$ZSH_THEME_GIT_PROMPT_CONFLICTS$conflicts$r
  (( changed ))   && s+=$ZSH_THEME_GIT_PROMPT_CHANGED$changed$r
  (( untracked )) && s+=$ZSH_THEME_GIT_PROMPT_UNTRACKED$untracked$r
  (( stashed ))   && s+=$ZSH_THEME_GIT_PROMPT_STASHED$stashed$r
  (( staged + conflicts + changed + untracked + stashed )) || s+=$ZSH_THEME_GIT_PROMPT_CLEAN
  _git_prompt=$s$r$ZSH_THEME_GIT_PROMPT_SUFFIX
}

autoload -U add-zsh-hook
add-zsh-hook precmd _git_prompt_update

# Default values for the appearance of the prompt.
ZSH_THEME_GIT_PROMPT_PREFIX=" ("
ZSH_THEME_GIT_PROMPT_SUFFIX=") "
ZSH_THEME_GIT_PROMPT_SEPARATOR="|"
ZSH_THEME_GIT_PROMPT_BRANCH="%{$fg_bold[magenta]%}"
ZSH_THEME_GIT_PROMPT_STAGED="%{$fg[red]%}%{●%G%}"
ZSH_THEME_GIT_PROMPT_CONFLICTS="%{$fg[red]%}%{✖%G%}"
ZSH_THEME_GIT_PROMPT_CHANGED="%{$fg[blue]%}%{✚%G%}"
ZSH_THEME_GIT_PROMPT_BEHIND="%{↓%G%}"
ZSH_THEME_GIT_PROMPT_AHEAD="%{↑%G%}"
ZSH_THEME_GIT_PROMPT_UNTRACKED="%{$fg[cyan]%}%{…%G%}"
ZSH_THEME_GIT_PROMPT_STASHED="%{$fg_bold[blue]%}%{⚑%G%}"
ZSH_THEME_GIT_PROMPT_CLEAN="%{$fg_bold[green]%}%{✔%G%}"
