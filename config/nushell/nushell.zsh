setopt INTERACTIVE_COMMENTS
alias n='_n #'

_n_accept_line() { _n_line=$BUFFER; zle .accept-line }
zle -N accept-line _n_accept_line

_n() {
  local line=${_n_line#"${_n_line%%[^ ]*}"}   # trim leading spaces
  local rest=${line#n }
  local first=${rest%% *}
  # real nu invocations: flags (n --version) and scripts (n foo.nu)
  if [[ $first == -* || $first == *.nu || -f $first ]]; then
    eval "command nu $rest"
  else
    command nu -c "$rest"
  fi
}

# on lines starting with "n ", don't mark unknown commands red
(( $+functions[_nu_orig_main_paint] )) ||
  functions -c _zsh_highlight_highlighter_main_paint _nu_orig_main_paint

_zsh_highlight_highlighter_main_paint() {
  if [[ $BUFFER == n\ * ]]; then
    local -A ZSH_HIGHLIGHT_STYLES=("${(@kv)ZSH_HIGHLIGHT_STYLES}")
    ZSH_HIGHLIGHT_STYLES[unknown-token]=none
  fi
  _nu_orig_main_paint "$@"
}
