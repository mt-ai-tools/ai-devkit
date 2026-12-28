# shellcheck shell=bash
# Claude Code's own files at a project's root: what it obeys or runs for a
# session. Each is a locked path, whether or not the project holds it yet.

# What a shell command may do with each file in a copy.
CLAUDE_FILE_SHELL_DENIED=shell-denied
CLAUDE_FILE_SHELL_ALLOWED=shell-allowed

# Each file, as "<name> <what a shell command may do with it in a copy>". A
# shell write of the first two is denied: each could loosen the fence.
# `CLAUDE.md` cannot, so it is held as the kit's own folder is held; a deny
# there would also make a rebase pull fail in a copy whenever the file
# changed at the origin. A file of this kind that a later Claude Code reads
# joins this list.
WORKPLACE_CLAUDE_FILES=(
  ".claude $CLAUDE_FILE_SHELL_DENIED"
  ".mcp.json $CLAUDE_FILE_SHELL_DENIED"
  "CLAUDE.md $CLAUDE_FILE_SHELL_ALLOWED"
)

# --- Transforms: values in, values out.

# Each of Claude Code's own files, one name per line.
list_claude_files() {
  local entry
  for entry in "${WORKPLACE_CLAUDE_FILES[@]}"; do
    printf '%s\n' "${entry%% *}"
  done
}

# Each of Claude Code's own files that a shell command may not write in a
# copy, one name per line.
list_shell_denied_claude_files() {
  local entry
  for entry in "${WORKPLACE_CLAUDE_FILES[@]}"; do
    [ "${entry#* }" = "$CLAUDE_FILE_SHELL_DENIED" ] || continue
    printf '%s\n' "${entry%% *}"
  done
}
