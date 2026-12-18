#!/usr/bin/env bash
set -euo pipefail
command -v apt-get >/dev/null || { echo "Install prerequisites manually and set SKIP_APT=1." >&2; exit 1; }
apt_cmd=(env DEBIAN_FRONTEND=noninteractive apt-get)
if (( EUID != 0 )); then
  apt_cmd=(sudo "${apt_cmd[@]}")
fi
install_packages() {
  "${apt_cmd[@]}" install -y --no-install-recommends "$@"
}
"${apt_cmd[@]}" update
if [[ $1 == clangd || $1 == all ]]; then
  command -v clangd >/dev/null || install_packages clangd
fi
if [[ $1 == clangd ]]; then exit 0; fi
install_packages ca-certificates git curl tar gzip python3
if [[ $1 == jdtls || $1 == all ]]; then
  command -v javac >/dev/null || install_packages default-jdk-headless
  command -v mvn >/dev/null || install_packages maven
fi
if [[ $1 == emacs || $1 == all ]]; then
  install_packages unzip ripgrep fd-find procps util-linux
  if ! command -v emacs >/dev/null; then
    install_packages gpgv xz-utils build-essential libncurses-dev libgnutls28-dev libtree-sitter-dev libxml2-dev libsqlite3-dev zlib1g-dev libgmp-dev libacl1-dev pkg-config texinfo
    install_packages "libgccjit-$(gcc -dumpversion)-dev"
  fi
fi
