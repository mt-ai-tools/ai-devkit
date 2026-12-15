#!/usr/bin/env bash
# Where the kit lies, found by git from the kit's own place, never from the
# caller's folder or a variable: a caller elsewhere must not be able to hand
# in a repository or a project of its own. Sourced, never executed.

. "$(dirname "${BASH_SOURCE[0]}")/git-variables.sh"
. "$(dirname "${BASH_SOURCE[0]}")/copy-record.sh"

# The kit's own root, two folders above this file.
KIT_PROJECT_KIT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/../.." && pwd -P)"

# --- The words a refusal hands the operator, in one place, so the suite
# asserts the wiring rather than the wording.

kit_project_no_repository_note() {
  printf 'The kit at %s lies in no project: no git repository holds it, as a sub-repository or as a plain folder.\n' "$1"
}

kit_project_record_unreadable_note() {
  printf '%s lies beside the copy the kit runs in, and cannot be read as a copy'\''s record.\n' "$1"
}

kit_project_project_missing_note() {
  printf '%s names %s as the project the copy was made from, and no folder stands there.\n' "$1" "$2"
}

# --- Reads: they look at the world and change nothing.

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

# Prints the project the kit serves: the kit's repository, or, where that
# repository is a copy with a record beside it, the project the record names,
# as a copy holds none of the project's own settings. Refused with a reason on
# stderr and status 1 for a kit in no repository, a record that cannot be
# read, and a record naming no folder.
#
# A record that is there but cannot be read is refused, never read as no
# copy: the copy's commands would then take the copy for the project and read
# every setting at its default, unseen.
find_kit_project() {
  local repository record text project
  repository="$(find_kit_repository)" || {
    kit_project_no_repository_note "$KIT_PROJECT_KIT_DIR" >&2
    return 1
  }
  record="$(copy_record_path "$repository")"
  if [ ! -e "$record" ] && [ ! -L "$record" ]; then
    printf '%s\n' "$repository"
    return 0
  fi
  text="$(read_copy_record "$repository")" || { kit_project_record_unreadable_note "$record" >&2; return 1; }
  project="$(copy_record_project "$text")"
  [ -d "$project" ] || { kit_project_project_missing_note "$record" "$project" >&2; return 1; }
  printf '%s\n' "$project"
}
