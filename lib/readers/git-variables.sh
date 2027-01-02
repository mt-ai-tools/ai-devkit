#!/usr/bin/env bash
# The git variables a caller's shell may hand down. git reads GIT_DIR and its
# like before any `git -C`, so one inherited would point every command at a
# repository the caller chose. Sourced, never executed.

. "$(dirname "${BASH_SOURCE[0]}")/command-records.sh"

# Unsets every variable git itself lists as local to a repository, in the
# shell that calls it. Status 1 where git's list cannot be read, with nothing
# unset.
clear_inherited_git_variables() {
  local -a names=()
  read_command_records names $'\n' git rev-parse --local-env-vars 2>/dev/null || return 1
  [ "${#names[@]}" -gt 0 ] || return 1
  unset "${names[@]}"
}
