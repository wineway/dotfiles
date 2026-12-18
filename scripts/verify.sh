#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
repo=$PWD
for file in init.el config.el packages.el; do
  test "$repo/emacs/doom/$file" -ef "${DOOMDIR:-${XDG_CONFIG_HOME:-$HOME/.config}/doom}/$file"
done
command -v jdtls >/dev/null
emacs --version | head -1
clangd --version
java -version
"${JDTLS_JAVA_HOME:-${XDG_DATA_HOME:-$HOME/.local/share}/jdtls/jdk}/bin/java" -version
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
cd "$work"
git init -q
mkdir src
echo 'int main() { return 0; }' > src/test.cpp
echo 'public class Main { String s = "ok"; }' > src/Main.java
export TERM=xterm-256color COLORTERM=truecolor
export DOTFILES_PROBE="$repo/scripts/verify.el"
for file in src/test.cpp src/Main.java; do
  export DOTFILES_FILE=$file
  if ! timeout 75 script -qec 'emacs -nw "$DOTFILES_FILE" -l "$DOTFILES_PROBE"' /dev/null </dev/null >log 2>&1 || ! grep -aq 'DOTFILES_PASS' log; then
    tail -c 1400 log >&2
    exit 1
  fi
  echo "Verified Doom, Evil, Corfu, Eglot and LSP startup for $file"
done
