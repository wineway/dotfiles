#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
export PATH="$HOME/.local/bin:$PATH"
action=${1:-all}
case $action in
  verify) exec scripts/verify.sh ;;
  link) exec scripts/link-config.sh ;;
  all|emacs|clangd|jdtls) ;;
  *) echo "Usage: $0 [all|emacs|clangd|jdtls|link|verify]" >&2; exit 2 ;;
esac
if [[ ${SKIP_APT:-0} != 1 ]]; then
  scripts/install-deps.sh "$action"
fi
if [[ $action == all || $action == clangd ]]; then
  clangd --version
fi
if [[ $action == all || $action == jdtls ]]; then
  jdtls/install.sh
  scripts/link-config.sh jdtls
fi
if [[ $action == all || $action == emacs ]]; then
  emacs/install.sh
  scripts/doom.sh
fi
if [[ $action == all ]]; then scripts/verify.sh; fi
