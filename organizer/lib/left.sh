#!/usr/bin/env bash
# What a session leaves behind: every standing brief and draft it wrote, and
# every one it holds taken, read off the headers and the marks rather than the
# session's own memory, which may have been compacted away by the time it
# ends. Sourced, never executed.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/header.sh"
. "$(dirname "${BASH_SOURCE[0]}")/names.sh"
. "$(dirname "${BASH_SOURCE[0]}")/briefs.sh"
. "$(dirname "${BASH_SOURCE[0]}")/marks.sh"
. "$(dirname "${BASH_SOURCE[0]}")/words.sh"

# --- Transforms.

# Where one brief or draft stands, from its draft value, its level and its
# holder: taken by its holder where one holds it, whichever session that is,
# else its kind at its level.
derive_left_standing() {
  local draft="$1" level="$2" held="$3"
  if [ -n "$held" ]; then
    left_taken_words "$held"
  elif is_draft_value "$draft"; then
    if [ -n "$level" ]; then left_draft_at_words "$level"; else left_draft_in_no_level_words; fi
  else
    if [ -n "$level" ]; then left_brief_at_words "$level"; else left_brief_in_no_level_words; fi
  fi
}

# --- Reads.

# Every standing brief and draft the session wrote or holds taken, one
# "<name><TAB><where it stands>" line each, in name order; nothing where there
# is none. A taken name is one line, however many files bear it. A tab parts
# the two because the lines leave the organizer, as held's do. A mark whose
# brief is gone is left out: the brief was finished, and the check shows the
# mark.
#
# Refused, with nothing printed, where an answer could leave out something the
# session left: the marks or the briefs cannot be listed, a mark's holder
# cannot be read, or a brief's writer cannot be. Either might be this session,
# and a session told it leaves nothing would end without a word about it.
list_left_briefs() {
  local plans="$1" marks="$2" session="$3" rows brief held since name summary after touches creates draft writer level lines=""
  local -A held_by shown
  is_session_id "$session" || { refuse_bad_session_note "$session" >&2; return 1; }
  rows="$(list_mark_rows "$marks")" || return 1
  while IFS="$HEADER_US" read -r brief held since; do
    [ -n "$brief" ] || continue
    is_session_id "$held" || { refuse_left_mark_unreadable_note "$brief" >&2; return 1; }
    held_by[$brief]="$held"
  done <<<"$rows"
  rows="$(list_brief_rows "$plans")" || return 1
  while IFS="$HEADER_US" read -r name summary after touches creates draft writer level; do
    [ -n "$name" ] || continue
    if [ -n "$writer" ] && ! is_session_id "$writer"; then
      refuse_left_writer_unreadable_note "$name" >&2
      return 1
    fi
    held="${held_by[$name]:-}"
    [ "$writer" = "$session" ] || [ "$held" = "$session" ] || continue
    [ -z "$held" ] || [ -z "${shown[$name]:-}" ] || continue
    shown[$name]=1
    lines+="$name"$'\t'"$(derive_left_standing "$draft" "$level" "$held")"$'\n'
  done <<<"$rows"
  printf '%s' "$lines"
}
