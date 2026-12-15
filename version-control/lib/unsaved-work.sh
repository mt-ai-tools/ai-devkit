# shellcheck shell=bash
# The unsaved work a copy holds, read one way for every kind of copy: what a
# refresh would lose, and what a removal would lose, which is wider. What the
# make itself left changed is nobody's work. Expects the words, copy changes,
# copy commits, copy processes and copy sub-repositories libraries sourced,
# and the kit's git variables reader.
#
# Each reading takes the copy, the standing of its sub-repositories, and what
# the make left changed as read_copy_changes prints it. The copy is an
# absolute path with no link in it, as the kernel names a process's working
# folder. A reading prints the work in words, nothing where there is none,
# and status 1 where the copy cannot be read: a caller then counts the copy
# as holding work.

# The names given one per line, joined into one list, the project called by
# its subject.
to_named_list() {
  local name joiner list=""
  joiner="$(unsaved_name_joiner_note)"
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    [ "$name" != . ] || name="$(copy_project_subject_log)"
    list+="${list:+$joiner}$name"
  done <<<"$1"
  printf '%s' "$list"
}

# The words so far, with one more kind of work said after them.
to_joined_words() {
  local joiner
  joiner="$(unsaved_kind_joiner_note)"
  printf '%s' "${1:+$1$joiner}$2"
}

# Adds a kind of work to the words so far, where the kind holds any: takes
# the words, the note naming the kind, and the names one per line.
to_work_words() {
  local words="$1" note="$2" names="$3" list said
  if [ -z "$names" ]; then
    printf '%s' "$words"
    return 0
  fi
  list="$(to_named_list "$names")"
  said="$("$note" "$list")"
  to_joined_words "$words" "$said"
}

# The files not committed, then the commits a refresh would lose. Takes the
# copy, the standing, what the make left, and the copy's repositories.
read_refresh_work() {
  local copy="$1" standing="$2" left="$3" repos="$4" changes files commits words=""
  changes="$(read_copy_changes "$copy" "$standing")" || return 1
  files="$(to_unsaved_files "$changes" "$left")"
  commits="$(read_repositories_holding holds_checked_out_commits "$copy" "$repos")" || return 1
  words="$(to_work_words "$words" unsaved_not_committed_note "$files")"
  to_work_words "$words" unsaved_not_pushed_note "$commits"
}

# What a refresh would lose: files not committed, and commits on the default
# branch or on what is checked out that the origin's default branch lacks.
#
# Runs in a subshell of its own, so the git variables it clears stay set in
# the caller's shell.
read_refresh_losses() (
  local copy="$1" standing="$2" left="$3" repos
  clear_inherited_git_variables || exit 1
  repos="$(read_copy_repositories "$copy" 2>/dev/null)" || exit 1
  read_refresh_work "$copy" "$standing" "$left" "$repos"
)

# What a removal would lose: what a refresh would, and commits that only
# other local branches hold, and stashes. A process working inside the copy
# counts too, as a removal would take its folder from under it.
read_removal_losses() (
  local copy="$1" standing="$2" left="$3" repos words branches stashes said inside=0
  clear_inherited_git_variables || exit 1
  repos="$(read_copy_repositories "$copy" 2>/dev/null)" || exit 1
  words="$(read_refresh_work "$copy" "$standing" "$left" "$repos")" || exit 1
  branches="$(read_repositories_holding holds_other_branch_commits "$copy" "$repos")" || exit 1
  stashes="$(read_repositories_holding holds_stash "$copy" "$repos")" || exit 1
  words="$(to_work_words "$words" unsaved_other_branches_note "$branches")"
  words="$(to_work_words "$words" unsaved_stashed_note "$stashes")"
  is_process_inside "$copy" || inside=$?
  case "$inside" in
    0) said="$(unsaved_process_inside_note)" ;;
    1) said="" ;;
    *) said="$(unsaved_processes_unreadable_note)" ;;
  esac
  [ -z "$said" ] || words="$(to_joined_words "$words" "$said")"
  printf '%s' "$words"
)
