#!/usr/bin/env bash
# Where a project's own lock files lie: one folder inside the project's git
# folder, where git tracks nothing and no listing of the project shows it.
# Found through the project the kit serves, never from the caller's folder.
# Sourced, never executed.

. "$(dirname "${BASH_SOURCE[0]}")/git-variables.sh"
. "$(dirname "${BASH_SOURCE[0]}")/kit-project.sh"

# The folder's name inside the project's git folder.
PROJECT_LOCKS_FOLDER="aidk-locks"

# --- Reads: they look at the world and change nothing.

# Prints the folder for the project's own locks, which need not stand yet. It
# lies in the git folder that every worktree of the project shares, so a lock
# taken in one is a lock in all. Refused with a reason on stderr and status 1
# where the kit serves no project; status 1 where git cannot name its folder.
#
# Runs in a subshell of its own, so the git variables it clears stay set in
# the caller's shell.
find_project_locks() (
  local served git_folder
  served="$(find_kit_project)" || exit 1
  clear_inherited_git_variables || exit 1
  git_folder="$(git -C "$served" rev-parse --path-format=absolute --git-common-dir 2>/dev/null)" || exit 1
  [ -n "$git_folder" ] || exit 1
  printf '%s/%s\n' "$git_folder" "$PROJECT_LOCKS_FOLDER"
)
