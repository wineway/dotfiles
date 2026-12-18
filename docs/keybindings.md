# Keybindings

Use these in Evil Normal state. SPC means Space. Navigation commands depend on the capabilities of the active language server.

| Keys | Action |
| --- | --- |
| `SPC e` or `SPC o p` | Toggle Treemacs with compact folders |
| `SPC ,` | Switch buffers in this workspace |
| `[b` / `]b` | Previous / next buffer |
| `SPC s s` / `SPC s S` | Document / workspace symbols |
| `SPC s b` / `SPC s w` | Search the buffer / search for the symbol at point |
| `gd` / `gD` | Definition / declaration |
| `gr` / `gI` | References / implementations |
| `gy` / `gK` | Type definition / signature inside a call |
| `gai` / `gao` | Incoming / outgoing calls |
| `g8` | Character information |
| `C-o` / `C-i` | Jump backward / forward. Tab also jumps forward in Normal state |
| `gX` | Evaluate a region. Visual state also retains `gr` for evaluation |

Only evaluate trusted code.
