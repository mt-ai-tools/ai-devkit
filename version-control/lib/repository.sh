# shellcheck shell=bash
# Whether a folder is a repository of its own. Where it is not, git run in it
# reads the repository around it instead, so whatever git says there is about
# another repository.

# Whether the folder is the top of a repository of its own, rather than
# nothing, a half-made clone, or a folder inside the repository around it.
is_own_repository() {
  local dir="$1" top real
  top="$(git -C "$dir" rev-parse --show-toplevel 2>/dev/null)" || return 1
  real="$(cd -- "$dir" 2>/dev/null && pwd -P)" || return 1
  [ -n "$top" ] && [ "$top" = "$real" ]
}
