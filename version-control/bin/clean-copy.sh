#!/usr/bin/env bash
# Hands out clean copies of the pushed work: the project and its
# sub-repositories whole, as their origins hold them, with pushes refused.
#
#   clean-copy.sh take <holder>         makes a clean copy for the holder (a
#                                       session's id or name) and prints its
#                                       path
#   clean-copy.sh free <copy> <holder>  removes the holder's clean copy,
#                                       whatever it holds; the copy by its
#                                       name or by its path
#   clean-copy.sh list                  each clean copy, its holder, and
#                                       whether the program that asked for it
#                                       runs
#
# Status: 0 when done; 1 for a refusal or a failed make, with one line on
# stderr that never carries a url, since a url may hold a credential. A
# make's own output is kept in the copy's log, beside the copy, and a failed
# take leaves no copy. Where the kit's settings cannot be read, the reader's
# own line is the refusal.
#
# The project is found from where this script sits, never from the caller's
# folder; in a copy, through the record beside it. Each take first sweeps the
# clean copies whose program has ended. A take never refreshes a copy that
# stands: a refresh would throw away whatever its holder is checking in it.
set -euo pipefail
shopt -s inherit_errexit

here="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
. "$here/../lib/words.sh"
. "$here/../lib/stopping.sh"
. "$here/../../lib/readers/config.sh"
. "$here/../lib/hold-text.sh"
. "$here/../../lib/runners/lock.sh"
. "$here/../lib/holds.sh"
. "$here/../lib/asking-program.sh"
. "$here/../lib/origin.sh"
. "$here/../lib/repository.sh"
. "$here/../lib/committed-modules.sh"
. "$here/../lib/copy-steps.sh"
. "$here/../lib/copy-pushes.sh"
. "$here/../lib/copy-fetches.sh"
. "$here/../lib/copy-left-out.sh"
. "$here/../lib/copy-repository.sh"
. "$here/../lib/copy-sub-repositories.sh"
. "$here/../lib/copy.sh"
. "$here/../lib/copy-record.sh"
. "$here/../lib/pool.sh"
. "$here/../lib/copy-changes.sh"
. "$here/../lib/copy-commits.sh"
. "$here/../lib/copy-processes.sh"
. "$here/../lib/unsaved-work.sh"
. "$here/../lib/copy-removal.sh"
. "$here/../lib/copy-make.sh"
. "$here/../lib/copy-make-hold.sh"
. "$here/../lib/copy-sweep.sh"

# The pool's folder for clean copies, which no other kind of copy shares.
CLEAN_COPY_KIND=clean

usage() {
  refuse_command "$CLEAN_COPY_NAME" clean_copy_usage_note
}

require_holder() {
  is_copy_name "$1" || refuse_command "$CLEAN_COPY_NAME" copy_name_bad_note "$COPY_LOG_SUFFIX" "$COPY_RECORD_SUFFIX"
}

# Sets project, folder, after and standing from the kit's settings.
read_settings() {
  local pool
  project="$(get_project_root)"
  pool="$(get_config_path AIDK_VERSION_CONTROL_COPIES)"
  after="$(get_config_path AIDK_VERSION_CONTROL_AFTER_COPY)"
  standing="$(get_config_word AIDK_VERSION_CONTROL_SUB_REPOSITORIES)"
  folder="$(make_copies_folder "$pool" "$CLEAN_COPY_KIND")" || refuse_command "$CLEAN_COPY_NAME" clean_copy_pool_unmade_note "$pool"
}

take() {
  local holder="$1" copy log program words
  # The project is the pushed work whole, so the make leaves no path out.
  # shellcheck disable=SC2034 # The make reads the array through its name.
  local -a no_paths=()
  require_holder "$holder"
  read_settings
  sweep_copies "$project" "$folder" "$standing" "$COPY_REMOVE_WHATEVER_IT_HOLDS" "$$"
  # The hold is given back however the take ends, so the trap reads globals:
  # a function's locals are gone by the time the script exits.
  taken_name="$holder"
  taken_text="$(hold_copy_make "$folder" "$taken_name" "$$")" || refuse_command "$CLEAN_COPY_NAME" clean_copy_take_running_note "$holder" "$folder"
  trap 'release_copy_make "$folder" "$taken_name" "$taken_text"' EXIT
  clear_unrecorded_copy "$folder" "$holder"
  copy="$folder/$holder"
  if [ -e "$copy" ] || [ -L "$copy" ]; then
    refuse_command "$CLEAN_COPY_NAME" clean_copy_stands_note "$copy"
  fi
  log="$(copy_log_path "$copy")"
  program="$(find_asking_program "$$")"
  words="$(make_recorded_copy "$project" "$folder" "$standing" no_paths "$after" "$program" "$holder")" ||
    fail_command_saying "$CLEAN_COPY_NAME" "$log" "$words"
  printf '%s\n' "$copy"
}

# The copy's name, from its name or from its path in the clean copies'
# folder. Status 1 for anything else.
to_clean_copy_name() {
  local given="${1%/}" parent
  if [[ "$given" == */* ]]; then
    parent="$(cd -- "${given%/*}/" 2>/dev/null && pwd -P)" || return 1
    [ "$parent" = "$folder" ] || return 1
    given="${given##*/}"
  fi
  is_copy_name "$given" || return 1
  printf '%s\n' "$given"
}

free() {
  local given="$1" holder="$2" name copy text recorded holders owner words
  require_holder "$holder"
  read_settings
  name="$(to_clean_copy_name "$given")" || refuse_command "$CLEAN_COPY_NAME" clean_copy_not_a_copy_note
  copy="$folder/$name"
  text="$(read_copy_record "$copy")" || refuse_command "$CLEAN_COPY_NAME" clean_copy_not_a_copy_note
  recorded="$(copy_record_project "$text")"
  [ "$recorded" = "$project" ] || refuse_command "$CLEAN_COPY_NAME" clean_copy_not_a_copy_note
  holders="$(copy_record_holders "$text")"
  owner="${holders%%$'\n'*}"
  [ "$owner" = "$holder" ] || refuse_command "$CLEAN_COPY_NAME" clean_copy_held_by_other_note "$copy" "$owner" "$holder"
  words="$(remove_copy "$project" "$folder" "$copy" "$standing" "$COPY_REMOVE_WHATEVER_IT_HOLDS")" ||
    refuse_command_saying "$CLEAN_COPY_NAME" "$words"
}

list() {
  local entry text recorded holders holder program pid start
  read_settings
  for entry in "$folder"/*; do
    is_copy_name "${entry##*/}" || continue
    if ! text="$(read_copy_record "$entry")"; then
      clean_copy_unrecorded_line_output "$entry"
      continue
    fi
    recorded="$(copy_record_project "$text")"
    [ "$recorded" = "$project" ] || continue
    holders="$(copy_record_holders "$text")"
    holder="${holders%%$'\n'*}"
    program="$(copy_record_program "$text")"
    read -r pid start <<<"$program"
    if [ -z "$program" ]; then
      clean_copy_unnamed_line_output "$entry" "$holder"
    elif is_program_gone "$pid" "$start"; then
      clean_copy_ended_line_output "$entry" "$holder"
    else
      clean_copy_running_line_output "$entry" "$holder"
    fi
  done
}

case "${1-}" in
  take) [ "$#" -eq 2 ] || usage; take "$2" ;;
  free) [ "$#" -eq 3 ] || usage; free "$2" "$3" ;;
  list) [ "$#" -eq 1 ] || usage; list ;;
  *) usage ;;
esac
