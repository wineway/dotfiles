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

## Review a Git diff

Press `SPC g d` inside a repository to browse the latest 200 commits reachable
from HEAD. Type a hash, date, author, or subject to filter the list. Use
`C-n` / `C-p` to select a commit and press Enter to compare it with the working tree.

With the cursor on the input line, Enter accepts the text as a Git revision
or range. Older commits are accessible by typing their hash directly.

| Input | Comparison |
| --- | --- |
| Empty | HEAD vs working tree, including staged changes |
| `HEAD~3`, a hash, branch, or tag | That revision vs working tree |
| `HEAD~3..HEAD` | Changes across the last three commits |
| `main...HEAD` | Changes since the merge base with main |

Untracked files and unsaved edits are excluded from the preview.

| Keys | Action |
| --- | --- |
| `j` / `k` | Preview the next / previous file in the tree |
| `]f` / `[f` | Next / previous changed file from either pane, keeping focus |
| `Tab` | Fold a folder or the selected file's parent |
| `Enter` | Switch between tree and diff, or toggle a folder |
| `]c` / `[c` | Next / previous hunk across files. Binary changes and pure renames stop at the file header |
| `df` | Open the corresponding working-tree line below the preview. Headers jump to the first change, deletions to the replacement or next surviving line. |
| `r` | Refresh from disk with the same resolved commits |
| `q` | Restore the previous layout from either review pane |

The editable file is the live copy, even when the preview compares historical
commits. `df` accounts for unsaved edits in the open buffer. It keeps the
column on unchanged lines and jumps to the start of a replacement block
or the next surviving line after a deletion. At the end of the file it
uses the last available line. Use `C-x o` to return to a review pane.
