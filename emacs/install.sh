#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
if command -v emacs >/dev/null; then
  exit 0
fi
archive=$(python3 ../scripts/releases.py emacs)
EMACS_VERSION=${archive#emacs-}
EMACS_VERSION=${EMACS_VERSION%.tar.xz}
prefix=$HOME/.local/share/emacs-builds/$EMACS_VERSION
mkdir -p "$HOME/.local/bin"
if [[ ! -x $prefix/bin/emacs ]]; then
  work=$(mktemp -d)
  trap 'rm -rf -- "$work"' EXIT
  cd "$work"
  for item in gnu-keyring.gpg emacs/$archive.sig emacs/$archive; do
    curl --retry 3 -fsSLO "https://ftp.gnu.org/gnu/$item"
  done
  gpgv --keyring "$work/gnu-keyring.gpg" --status-fd 1 "$archive.sig" "$archive" > status
  grep -Fq "VALIDSIG " status
  sha256sum "$archive"
  tar -xf "$archive"
  cd "emacs-$EMACS_VERSION"
  ./configure --prefix="$prefix" --without-x --without-sound --without-dbus --with-native-compilation=yes --with-tree-sitter
  make -j"${JOBS:-4}"
  make install
fi
for cmd in emacs emacsclient; do
  path=$HOME/.local/bin/$cmd
  if [[ -e $path || -L $path ]]; then
    [[ $path -ef $prefix/bin/$cmd ]] && continue
    echo "Existing $path differs. Back it up before switching versions." >&2
    exit 1
  fi
  ln -s "$prefix/bin/$cmd" "$path"
done
emacs --version | head -1
