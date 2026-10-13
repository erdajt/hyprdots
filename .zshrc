export ZSH="$HOME/.oh-my-zsh"

ZSH_THEME="robbyrussell"

# Uncomment the following line if pasting URLs and other text is messed up.
# DISABLE_MAGIC_FUNCTIONS="true"

plugins=(git zsh-vi-mode)

source $ZSH/oh-my-zsh.sh

ZVM_INSERT_MODE_CURSOR=$ZVM_CURSOR_STEADY_BLOCK
ZVM_NORMAL_MODE_CURSOR=$ZVM_CURSOR_STEADY_BLOCK


# SETTINGS
HIST_STAMPS="dd.mm.yyyy"
DISABLE_AUTO_TITLE="true"
export LANG=en_US.UTF-8

# Local PostgreSQL connection defaults
export PGHOST="${PGHOST:-127.0.0.1}"
export PGUSER="${PGUSER:-erdajt}"
export PGDATABASE="${PGDATABASE:-erdajt}"

# editor for local and remote sessions
if [[ -n $SSH_CONNECTION ]]; then
  export EDITOR='nvim'
else
  export EDITOR='nvim'
fi

# ALIASES
alias zshconfig="nvim ~/.zshrc"
alias vim=nvim
alias ohmyzsh="nvim ~/.oh-my-zsh"
remindme() {
  notify-send "$@"
}
alias cewl="~/htb/tools/CeWL/cewl.rb"

# goenv
export GOPATH="${GOPATH:-$HOME/go}"
export GOBIN="${GOBIN:-$GOPATH/bin}"
export PATH="$GOBIN:$PATH"
export PATH="$HOME/.goenv/bin:$PATH"
eval "$(goenv init -)"

# java & android
export JAVA_HOME=/usr/lib/jvm/java-21-openjdk/
export PATH=$JAVA_HOME/bin:$PATH

export ANDROID_HOME=$HOME/Android/Sdk
export PATH=$PATH:$ANDROID_HOME/emulator
export PATH=$PATH:$ANDROID_HOME/platform-tools
export PATH=$PATH:$ANDROID_HOME/tools

# nvm
export NVM_DIR="$HOME/.nvm"
[ -s "$NVM_DIR/nvm.sh" ] && \. "$NVM_DIR/nvm.sh"  # This loads nvm
[ -s "$NVM_DIR/bash_completion" ] && \. "$NVM_DIR/bash_completion"

# pyenv
export PYENV_ROOT="$HOME/.pyenv"
[[ -d $PYENV_ROOT/bin ]] && export PATH="$PYENV_ROOT/bin:$PATH"
eval "$(pyenv init - bash)"
eval "$(pyenv virtualenv-init -)"
export PATH="$HOME/.local/bin:$PATH"

# nvidia
export WLR_NO_HARDWARE_CURSORS=1
export GBM_BACKEND=nvidia-drm
export __GLX_VENDOR_LIBRARY_NAME=nvidia
export LIBVA_DRIVER_NAME=nvidia
export PATH="$HOME/.local/bin:$PATH"
