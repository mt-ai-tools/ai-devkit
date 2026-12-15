# shellcheck shell=bash
# The removal of a copy, with its record and its log. Expects the words,
# repository, hold text, copy steps, copy sub-repositories and unsaved work
# libraries sourced, and the kit's copy record and git variables readers.

# How a removal treats unsaved work: it keeps a copy that holds any, or it
# removes the copy whatever it holds.
COPY_REMOVE_IF_CLEAN=if-clean
COPY_REMOVE_WHATEVER_IT_HOLDS=whatever-it-holds

# The name a copy is set aside under before it is deleted. It begins with a
# dot, which no holder's name may, so a deletion cut short leaves nothing
# that is read as a copy.
COPY_SET_ASIDE_TEMPLATE=".removing.XXXXXX"

# The record's text, where the path is a copy of the project that lies
# directly in the folder: no link, named as a holder may be, a repository of
# its own, with a record that names the project. Status 1, printing nothing,
# for anything else. Takes the project, the folder with no link in it, and
# the path.
#
# This is the check that keeps a removal from any folder but a copy that the
# kit's make wrote: a path may come from an event that someone else wrote.
read_removable_record() {
  local project="$1" folder="$2" copy="${3%/}" name parent text recorded
  [[ "$copy" == /* ]] || return 1
  name="${copy##*/}"
  is_hold_name "$name" || return 1
  [ -d "$copy" ] && [ ! -L "$copy" ] || return 1
  parent="$(cd -- "${copy%/*}/" 2>/dev/null && pwd -P)" || return 1
  [ "$parent" = "$folder" ] || return 1
  is_own_repository "$copy" || return 1
  text="$(read_copy_record "$copy")" || return 1
  recorded="$(copy_record_project "$text")"
  [ "$recorded" = "$project" ] || return 1
  printf '%s\n' "$text"
}

# Removes the copy with its record and its log. Takes the project, the pool's
# folder for the copy's kind, the copy, the standing of its sub-repositories,
# and how it treats unsaved work. Prints nothing where it removed the copy.
# Status 1, with why on stdout, where it refuses the path, keeps the copy, or
# is cut short.
#
# The copy is renamed before it is deleted, so a deletion cut short leaves no
# copy behind, only a folder set aside. Its record and log go into the same
# folder, so nothing is left that names a copy no longer there.
#
# Runs in a subshell of its own, so the git variables it clears stay set in
# the caller's shell.
remove_copy() (
  local project="$1" folder="$2" copy="$3" standing="$4" how="$5"
  local text left losses aside record log file
  clear_inherited_git_variables || {
    copy_git_variables_unreadable_note
    exit 1
  }
  if [ "$how" != "$COPY_REMOVE_IF_CLEAN" ] && [ "$how" != "$COPY_REMOVE_WHATEVER_IT_HOLDS" ]; then
    remove_unknown_how_note "$COPY_REMOVE_IF_CLEAN" "$COPY_REMOVE_WHATEVER_IT_HOLDS"
    exit 1
  fi
  is_copy_standing "$standing" || {
    copy_unknown_standing_note "$standing"
    exit 1
  }
  folder="$(cd -- "$folder" 2>/dev/null && pwd -P)" || folder=""
  if [ -z "$folder" ] || ! text="$(read_removable_record "$project" "$folder" "$copy")"; then
    remove_not_a_copy_note "$copy"
    exit 1
  fi
  copy="${copy%/}"
  copy="$folder/${copy##*/}"
  if [ "$how" = "$COPY_REMOVE_IF_CLEAN" ]; then
    left="$(copy_record_changed "$text")"
    losses="$(read_removal_losses "$copy" "$standing" "$left")" || losses="$(unsaved_unreadable_note)"
    if [ -n "$losses" ]; then
      remove_kept_note "$copy" "$losses"
      exit 1
    fi
  fi
  aside="$(mktemp -d -- "$folder/$COPY_SET_ASIDE_TEMPLATE")" || {
    remove_not_set_aside_note "$copy"
    exit 1
  }
  if ! mv -- "$copy" "$aside/"; then
    rmdir -- "$aside"
    remove_not_set_aside_note "$copy"
    exit 1
  fi
  record="$(copy_record_path "$copy")"
  log="$(copy_log_path "$copy")"
  for file in "$record" "$log"; do
    if [ -e "$file" ] || [ -L "$file" ]; then
      mv -- "$file" "$aside/" || {
        remove_cut_short_note "$copy" "$aside"
        exit 1
      }
    fi
  done
  rm -rf -- "$aside" || {
    remove_cut_short_note "$copy" "$aside"
    exit 1
  }
)
