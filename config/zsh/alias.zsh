alias vi="nvim"
alias vim="nvim"

alias -g ...='../..'
alias -g ....='../../..'
alias -g .....='../../../..'
alias -g ......='../../../../..'

alias l='ls -lah'
alias ll='ls -lh'
alias la='ls -lAh'
alias lsa='ls -lah'

alias lg='lazygit'

mkdir() {
  command mkdir "$@" || return
  local last="${@[-1]}"
  [[ -d "$last" ]] && cd -- "$last"
}
