#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
data="${XDG_DATA_HOME:-$HOME/.local/share}/jdtls"
mkdir -p "$data"
work=$(mktemp -d "$data/.install.XXXXXX")
trap 'rm -rf -- "$work"' EXIT
install_archive() {
  local target=$1 file=$2 component=$3 strip=$4 url hash
  [[ -x $target/bin/$file ]] && return
  [[ ! -e $target ]] || { echo "Incomplete install: $target" >&2; exit 1; }
  read -r url hash < <(python3 scripts/releases.py "$component")
  [[ $url == https://* && $hash =~ ^[a-fA-F0-9]{64}$ ]]
  curl -fsSL --retry 3 "$url" -o "$work/archive.tar.gz"
  echo "$hash  $work/archive.tar.gz" | sha256sum -c -
  mkdir "$work/unpack"
  tar -xzf "$work/archive.tar.gz" --strip-components="$strip" -C "$work/unpack"
  test -x "$work/unpack/bin/$file"
  mv -T "$work/unpack" "$target"
}
install_archive "$data/jdk" java jdk 1
install_archive "$data/server" jdtls jdtls 0
