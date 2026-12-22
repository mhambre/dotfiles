##############
##  Aliases ##
##############
if command -v nvim >/dev/null 2>&1; then
  alias vim='nvim'
  alias vi='vim'
else
  alias vim='vim'
  alias vi='vim'
fi

# Git aliases
alias it="git"
alias got="git"
alias gp="git pull"
alias gpfo="git push --force origin"
alias gpo="git push origin"
alias gf="git fetch"

alias src="source ~/.bashrc"
alias la="ls -la"
alias lg="lazygit"
alias k9="kill -9"

# Kubernetes aliases
function krpc () {
  # Drop caches on the pod's node
  if [[ $# -ne 2 || -z "$1" || -z "$2" ]]; then
    echo "Usage: krpc <namespace> <pod>" >&2
    return 1
  fi

  kubectl debug -n "$1" "pod/$2" --image=busybox --profile=sysadmin --attach=true -- \
    sh -c 'sync && echo 3 > /proc/sys/vm/drop_caches'
}

# Universal unix locations
alias cdap="cd ~/.agents/prompts/"
