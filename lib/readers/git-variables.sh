#!/usr/bin/env bash
# The git variables a caller's shell may hand down. git reads GIT_DIR and its
# like before any `git -C`, so one inherited would point every command at a
# repository the caller chose. Sourced, never executed.

# Unsets every variable git itself lists as local to a repository, in the
# shell that calls it. Status 1 where git's list cannot be read, with nothing
# unset.
clear_inherited_git_variables() {
  local -a names=()
  # shellcheck disable=SC2312 # The read's status is waited for below.
  mapfile -t names < <(git rev-parse --local-env-vars 2>/dev/null)
  wait "$!" || return 1
  [ "${#names[@]}" -gt 0 ] || return 1
  unset "${names[@]}"
}
