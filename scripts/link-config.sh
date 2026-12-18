#!/usr/bin/env bash
set -euo pipefail
repo=$(cd "$(dirname "$0")/.." && pwd -P)
backup=""
link_config() {
  local src=$1 dest=$2
  test -e "$src"
  if [[ -L $dest && $src -ef $dest ]]; then return; fi
  mkdir -p "$(dirname "$dest")"
  if [[ -e $dest || -L $dest ]]; then
    if [[ -z $backup ]]; then
      mkdir -p "$HOME/.local/state"
      backup=$(mktemp -d "$HOME/.local/state/dotfiles.XXXXXXXX")
      echo "Backup: $backup"
    fi
    mkdir -p "$backup$(dirname "$dest")"
    mv -T "$dest" "$backup$dest"
  fi
  ln -sT "$src" "$dest"
  echo "$dest -> $src"
}
case ${1:-all} in
  all|emacs|jdtls) ;;
  *) exit 2 ;;
esac
if [[ ${1:-all} =~ ^(all|emacs)$ ]]; then
  for file in init.el config.el packages.el lisp/diff-review.el; do
    link_config "$repo/emacs/doom/$file" "${DOOMDIR:-${XDG_CONFIG_HOME:-$HOME/.config}/doom}/$file"
  done
fi
if [[ ${1:-all} =~ ^(all|jdtls)$ ]]; then
  link_config "$repo/jdtls/jdtls" "$HOME/.local/bin/jdtls"
fi
