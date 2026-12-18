#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
doom=${EMACSDIR:-${XDG_CONFIG_HOME:-$HOME/.config}/emacs}
export GIT_HTTP_LOW_SPEED_LIMIT=${GIT_HTTP_LOW_SPEED_LIMIT:-1}
export GIT_HTTP_LOW_SPEED_TIME=${GIT_HTTP_LOW_SPEED_TIME:-120}
if [[ ! -e $doom ]]; then
  git clone --depth 1 https://github.com/doomemacs/core.git "$doom"
fi
test -x "$doom/bin/doom"
git -C "$doom" submodule update --init --depth 1
scripts/link-config.sh emacs
export EMACS
EMACS=$(command -v emacs)
version=$("$EMACS" -Q --batch --eval '(princ emacs-version)')
# Doom skips fetching straight.el if a failed download left its directory behind.
straight=$doom/.local/straight/repos/straight.el
if [[ -d $straight/.git && ! -f $straight/straight.el ]] &&
   ! git -C "$straight" rev-parse --verify HEAD >/dev/null 2>&1; then
  failed=$(mktemp -d "$doom/.local/incomplete.XXXXXX")
  mv "$straight" "$failed/"
  echo "Retained incomplete download in $failed"
fi
if [[ -e $doom/.local/etc/@/init.$version.el ]]; then
  "$doom/bin/doom" -! sync
else
  "$doom/bin/doom" -! install --no-config --no-env
fi
