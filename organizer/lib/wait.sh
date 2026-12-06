#!/usr/bin/env bash
# A brief's wait on another: written into its after list, and read back.
# Sourced, never executed.
#
# The after list is the one record of what a brief waits on, whether written
# when the brief was planned or later, by a session that found it must wait
# for another session's brief to be finished: the list, take and the check
# already read it, and finishing the brief waited for takes the name out as it
# takes out any other, so a wait written here ends with no step of its own.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/header.sh"
. "$(dirname "${BASH_SOURCE[0]}")/names.sh"
. "$(dirname "${BASH_SOURCE[0]}")/flow-list.sh"
. "$(dirname "${BASH_SOURCE[0]}")/briefs.sh"
. "$(dirname "${BASH_SOURCE[0]}")/check.sh"
. "$(dirname "${BASH_SOURCE[0]}")/done.sh"
. "$(dirname "${BASH_SOURCE[0]}")/words.sh"

# --- Transforms.

# The briefs' rows given, with the after list of the brief named replaced by
# the comma-joined list given, every other row as it was.
with_after_row() {
  local rows="$1" brief="$2" items="$3" row
  local -A fields
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    parse_brief_row "$row" fields || return 1
    [ -n "${fields[name]}" ] || continue
    [ "${fields[name]}" != "$brief" ] || fields[after]="$(format_flow_list "$items")"
    format_brief_row fields
  done <<<"$rows"
}

# --- Reads.

# The briefs a brief waits on, one a line, in the order its after list names
# them; nothing where it waits on none. Refused, with nothing printed, where
# the brief is unknown, its file or its after list cannot be read, or the
# list names a brief no one level holds: whoever asks is deciding whether a
# wait is over, and a name left behind is never read as finished, as the check
# never reads one so either. A brief lying in no level, or in two, is no
# answer either: it cannot be finished by name, so the wait on it could never
# end.
list_awaited_briefs() {
  local plans="$1" brief="$2" file after items item list=()
  refuse_unknown_brief "$plans" "$brief" || return 1
  file="$(find_brief_file "$plans" "$brief")"
  if ! after="$(read_header_fields "$file" after)"; then
    refuse_header_unreadable_note "$brief" >&2
    return 1
  fi
  if ! items="$(parse_flow_list "$after")"; then
    refuse_header_unreadable_note "$brief" >&2
    return 1
  fi
  IFS=, read -ra list <<<"$items"
  for item in "${list[@]}"; do
    file=""
    if is_brief_name "$item"; then
      file="$(find_brief_file "$plans" "$item")"
    fi
    if [ -z "$file" ]; then
      refuse_awaited_missing_note "$brief" "$item" >&2
      return 1
    fi
  done
  for item in "${list[@]}"; do
    printf '%s\n' "$item"
  done
}

# --- Writes.

# Write a wait into a brief: the brief given to wait on added to the end of
# its after list, and the path changed printed, for whoever called it to
# commit; nothing printed where it already waits on it, since nothing changed.
# Only the after line changes, every other byte copied as it stood, through a
# hidden copy beside the brief, wherever it lies, moved into place, as
# finishing writes a waiter.
#
# Refused, changing nothing, where either brief is unknown, the two are one,
# the brief's file or its after list cannot be read, or the wait would close a
# cycle: a brief on a cycle can never start, and the check would show every
# brief on it as broken, the one whose session waits among them.
write_wait() {
  local plans="$1" brief="$2" on="$3" file after items rows cycle line text hidden
  refuse_unknown_brief "$plans" "$brief" || return 1
  refuse_unknown_brief "$plans" "$on" || return 1
  if [ "$brief" = "$on" ]; then
    refuse_wait_self_note "$brief" >&2
    return 1
  fi
  file="$(find_brief_file "$plans" "$brief")"
  if ! after="$(read_header_fields "$file" after)"; then
    refuse_header_unreadable_note "$brief" >&2
    return 1
  fi
  if ! items="$(parse_flow_list "$after")"; then
    refuse_header_unreadable_note "$brief" >&2
    return 1
  fi
  ! has_list_item "$items" "$on" || return 0
  items="${items:+$items,}$on"
  rows="$(list_brief_rows "$plans")" || return 1
  rows="$(with_after_row "$rows" "$brief" "$items")" || return 1
  if ! cycle="$(derive_cycle_names "$rows")"; then
    refuse_wait_cycle_unknown_note "$brief" "$on" >&2
    return 1
  fi
  if has_list_item "${cycle//$'\n'/,}" "$brief"; then
    refuse_wait_cycle_note "$brief" "$on" >&2
    return 1
  fi
  line="$(find_header_line "$file" after)"
  text="after: $(format_flow_list "$items")"
  hidden="$(dirname "$file")/.$brief.wait.$$"
  if ! write_with_line "$file" "$line" "$text" "$hidden" 2>/dev/null \
    || ! mv "$hidden" "$file" 2>/dev/null; then
    rm -f "$hidden" 2>/dev/null || true
    refuse_wait_unwritten_note "$brief" >&2
    return 1
  fi
  printf '%s\n' "$file"
}
