#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
repo=$PWD
for file in init.el config.el packages.el lisp/diff-review.el; do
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
echo '// anchor' >> src/test.cpp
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

# Build a local history without using a developer's Git identity or hooks.
export GIT_AUTHOR_NAME=Review GIT_AUTHOR_EMAIL=review@example.invalid
export GIT_COMMITTER_NAME=$GIT_AUTHOR_NAME GIT_COMMITTER_EMAIL=$GIT_AUTHOR_EMAIL
git add src
base=$(git commit-tree "$(git write-tree)" -m base)
echo '// first change' >> src/test.cpp
echo '// second change' >> src/Main.java
git add src
git update-ref HEAD "$(git commit-tree "$(git write-tree)" -p "$base" -m changes)"
sed -i '1s/int main/bool changed/; 1i// local prefix' src/test.cpp
echo '// local change' >> src/test.cpp
export DOTFILES_PROBE="$repo/scripts/verify-review.el"
if ! timeout 30 script -qec 'stty cols 120 rows 40; emacs -nw -l "$DOTFILES_PROBE"' /dev/null </dev/null >log 2>&1 || ! grep -aq 'REVIEW_PASS' log; then
  tail -c 1400 log >&2
  exit 1
fi
echo "Verified diff review for committed and working-tree changes"
