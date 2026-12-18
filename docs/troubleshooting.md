# Troubleshooting and rollback

## Startup

Run `type -a emacs` and `emacs --version` to check which executable your shell uses. In Bash, `hash -r` clears remembered command paths. If your installed Emacs lacks a feature needed by Doom, update it before rerunning setup.

Check `printenv TERM COLORTERM` inside the terminal where Emacs runs. Remote sessions should advertise the capabilities of the actual terminal. Check `M-x list-colors-display` in Emacs.

Doom normally lives under `~/.config/emacs`. Avoid replacing an unrelated Emacs installation. The scripts honor `XDG_CONFIG_HOME`, `DOOMDIR` and `EMACSDIR`. Keep overrides consistent across setup and interactive sessions.

## Package downloads

Retry the failed component after connectivity returns. An incomplete straight.el checkout without a HEAD or entry file is moved aside under Doom's local directory before retrying. Existing complete plugin source caches from a trusted installation can be reused. Never publish package caches or credentials.

## Language servers

- Run `./bootstrap.sh verify` after installation. Use `M-x eglot-events-buffer` and the Messages buffer for diagnostics.
- For C/C++, generate a compilation database with the project's build system. With CMake, enable `CMAKE_EXPORT_COMPILE_COMMANDS` and make the generated database discoverable by clangd.
- For Java, check `command -v jdtls`. The launcher uses `$XDG_DATA_HOME/jdtls`, defaulting to `~/.local/share/jdtls`. Override `JDTLS_HOME` for the server or `JDTLS_JAVA_HOME` for its runtime. Both should point to installation directories containing a bin directory.

## Restore an earlier file

Save edits first. Set BACKUP to the absolute backup directory printed by the link step. The following example restores the default Doom configuration file if a saved copy exists.

```bash
file="$HOME/.config/doom/config.el"
if [[ -n "$BACKUP" && -L "$file" && -f "$BACKUP$file" ]]; then
  cp -a --remove-destination "$BACKUP$file" "$file"
fi
```

For a file that had no previous copy, remove only the generated symlink. The checkout retains the source file.
