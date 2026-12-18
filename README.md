# Terminal Doom Emacs

A keyboard-driven Emacs setup with Evil, Treemacs, Corfu and Eglot. It uses clangd for C/C++ and Eclipse JDT LS for Java. The installer supports Ubuntu. You can keep the checkout anywhere in your home directory.

## Install

Run as the user who will use Emacs. Install Git first if necessary. The installer uses sudo only for Ubuntu packages when run as a regular user.

```sh
git clone https://github.com/wineway/dotfiles.git
cd dotfiles
export PATH="$HOME/.local/bin:$PATH"
./bootstrap.sh
emacs -nw
```

Keep `~/.local/bin` on your PATH in future sessions. Installation needs network access. If you already have the system packages, use `SKIP_APT=1 ./bootstrap.sh` to skip package management.

| Command | Purpose |
| --- | --- |
| `./bootstrap.sh emacs` | Set up Emacs and Doom, link the configuration and synchronize packages |
| `./bootstrap.sh clangd` | Install clangd if missing. Leave project and user settings untouched |
| `./bootstrap.sh jdtls` | Install the Java language server, its private runtime and launcher |
| `./bootstrap.sh link` | Link Doom files and the Java launcher without downloading anything |
| `./bootstrap.sh verify` | Open temporary C++ and Java projects in terminal Emacs and check both language servers |

## What changes

The checkout remains the source of the linked files. Keep it in place. The link step moves existing files into a new backup directory under `~/.local/state` and prints its location. Running the same step again leaves correct links alone.

| Source | Default destination |
| --- | --- |
| `emacs/doom/init.el` | `~/.config/doom/init.el` |
| `emacs/doom/config.el` | `~/.config/doom/config.el` |
| `emacs/doom/packages.el` | `~/.config/doom/packages.el` |
| `emacs/doom/lisp/diff-review.el` | `~/.config/doom/lisp/diff-review.el` |
| `jdtls/jdtls` | `~/.local/bin/jdtls` |

The installer reuses Emacs on PATH. If missing, it builds a terminal edition from a stable GNU source archive and checks the GNU signature. Set `JOBS` to control parallel compilation. Doom uses its upstream default branch on first install and manages its own dependencies. Existing checkouts are reused.

The Java installer selects an Eclipse milestone and an architecture-specific Temurin LTS runtime, checks their published SHA-256 digests, and stores both under the user data directory. The launcher sets JAVA_HOME only for the server. The installer keeps existing Java development tools and uses Ubuntu packages for missing tools. Re-running setup does not force upgrades.

## Daily use

After changing Doom modules or packages, run `~/.config/emacs/bin/doom sync` and restart Emacs. Review `git diff` before committing. Keep credentials and private settings outside this public repository.

[Keybindings](docs/keybindings.md) · [Troubleshooting and rollback](docs/troubleshooting.md)
