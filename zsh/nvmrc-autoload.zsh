autoload -U add-zsh-hook

_nvmrc_resolve() {
  local want=${1#v} d
  [[ -d $NVM_DIR/versions/node/v$want ]] && { print -r -- v$want; return }
  for d in $NVM_DIR/versions/node/v${want}.*(NnOn/); do print -r -- ${d:t}; return; done
  return 1
}

load-nvmrc() {
  local dir=$PWD file=""
  while [[ -n $dir ]]; do
    [[ -r $dir/.nvmrc ]] && { file=$dir/.nvmrc; break }
    dir=${dir%/*}
  done

  local want
  if [[ -n $file ]]; then
    want=$(<$file); want=${want//[[:space:]]/}
  else
    [[ -r $NVM_DIR/alias/default ]] && want=$(<$NVM_DIR/alias/default)
  fi
  [[ -n $want ]] || return

  local ver
  ver=$(_nvmrc_resolve $want) || { print "nvm: $want not installed (run: nvm install $want)"; return }

  local bin=$NVM_DIR/versions/node/$ver/bin
  [[ $PATH == $bin:* ]] && return
  path=($bin ${path:#$NVM_DIR/versions/node/*/bin})
  export NVM_BIN=$bin NVM_INC=$NVM_DIR/versions/node/$ver/include/node
}
add-zsh-hook chpwd load-nvmrc
load-nvmrc

nvm() {
  unfunction nvm
  source "$NVM_DIR/nvm.sh" --no-use
  nvm "$@"
}
