#!/usr/bin/env bash
# Where the kit lies, found by git from the kit's own place, never from the
# caller's folder or a variable: a caller elsewhere must not be able to hand
# in a repository of its own. Sourced, never executed.

. "$(dirname "${BASH_SOURCE[0]}")/git-variables.sh"

# The kit's own root, two folders above this file.
KIT_PROJECT_KIT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)"

# Prints the kit's repository: the repository above a kit mounted as a
# sub-repository, else the repository around a kit kept as a plain folder.
# Status 1, printing nothing, for a kit cloned loose or lying in no repository.
#
# The kit's own top is asked first. A kit kept as a plain folder inside a
# project that is itself a sub-repository would otherwise be handed the
# repository above that project.
#
# Runs in a subshell of its own, so the git variables it clears stay set in
# the caller's shell.
find_kit_repository() (
  local top repository
  clear_inherited_git_variables || exit 1
  top="$(git -C "$KIT_PROJECT_KIT_DIR" rev-parse --show-toplevel 2>/dev/null)" || exit 1
  [ -n "$top" ] || exit 1
  if [ "$top" != "$KIT_PROJECT_KIT_DIR" ]; then
    printf '%s\n' "$top"
    exit 0
  fi
  repository="$(git -C "$KIT_PROJECT_KIT_DIR" rev-parse --show-superproject-working-tree 2>/dev/null)" || exit 1
  [ -n "$repository" ] || exit 1
  printf '%s\n' "$repository"
)
