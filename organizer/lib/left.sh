#!/usr/bin/env bash
# What a session leaves behind: every standing brief and draft it wrote, and
# every one it holds taken, and how far each brief got, read off the headers,
# the steps and the marks rather than the session's own memory, which may have
# been compacted away by the time it ends. Sourced, never executed.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/header.sh"
. "$(dirname "${BASH_SOURCE[0]}")/names.sh"
. "$(dirname "${BASH_SOURCE[0]}")/briefs.sh"
. "$(dirname "${BASH_SOURCE[0]}")/steps.sh"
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

# The lines list_left_briefs prints, from what it collected, all passed by
# name: the names, their standings and their steps counts, index for index,
# each count "<built> <all>" or empty; how many files bear each name; and at
# which index each taken name sits. One "<name><TAB><where it stands>" line
# each, in the order given, the count added where one stands. A tab parts the
# two because the lines leave the organizer, as held's do.
#
# A taken name borne by files in two places carries no count: its one line
# stands for both, and whose steps it would show cannot be told. Every file
# bearing the name is counted, the session's or not, so which of them came
# first cannot decide whether a taken line shows a count.
derive_left_lines() {
  local -n _names="$1" _standings="$2" _counts="$3" _files="$4" _at="$5"
  local _i _name _count _line _built _all _lines=""
  for _i in "${!_names[@]}"; do
    _name="${_names[$_i]}"
    _count="${_counts[$_i]}"
    [ "${_at[$_name]:-}" != "$_i" ] || [ "${_files[$_name]}" -eq 1 ] || _count=""
    _line="${_standings[$_i]}"
    if [ -n "$_count" ]; then
      read -r _built _all <<<"$_count"
      _line="$(left_steps_words "$_line" "$_built" "$_all")"
    fi
    _lines+="$_name"$'\t'"$_line"$'\n'
  done
  printf '%s' "$_lines"
}

# --- Reads.

# Every standing brief and draft the session wrote or holds taken, one line
# each as derive_left_lines builds it, in name order; nothing where there is
# none. A taken name is one line, however many files bear it. A mark whose
# brief is gone is left out: the brief was finished, and the check shows the
# mark.
#
# Where a brief stands carries how many of its steps are built, of all it
# has, read off its Steps section, so a session ending can say how far each
# got. A draft carries none: it has no steps until it is written as a brief,
# and its text is free, so a numbered list in it would read as steps it does
# not have.
#
# Refused, with nothing printed, where an answer could leave out something the
# session left: the marks or the briefs cannot be listed, a mark's holder
# cannot be read, or a brief's writer cannot be. Either might be this session,
# and a session told it leaves nothing would end without a word about it. A
# listed brief whose file cannot be read is refused too, rather than shown as
# having no steps.
list_left_briefs() {
  local plans="$1" marks="$2" session="$3" rows row held name writer steps
  local -a names=() standings=() counts=()
  local -A held_by at files fields
  is_session_id "$session" || { refuse_bad_session_note "$session" >&2; return 1; }
  list_mark_holders "$marks" refuse_left_mark_unreadable_note held_by || return 1
  rows="$(list_brief_rows "$plans")" || return 1
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    parse_brief_row "$row" fields || return 1
    name="${fields[name]}"
    writer="${fields[$WRITER_FIELD]}"
    [ -n "$name" ] || continue
    files[$name]=$((${files[$name]:-0} + 1))
    if [ -n "$writer" ] && ! is_session_id "$writer"; then
      refuse_left_writer_unreadable_note "$name" >&2
      return 1
    fi
    held="${held_by[$name]:-}"
    [ "$writer" = "$session" ] || [ "$held" = "$session" ] || continue
    # shellcheck disable=SC2031 # This at is this function's own; with_level_order changes a local of its own.
    [ -z "$held" ] || [ -z "${at[$name]:-}" ] || continue
    steps=""
    if ! is_draft_value "${fields[$DRAFT_FIELD]}"; then
      if ! steps="$(read_steps_section "$(brief_path "$plans" "${fields[level]}" "$name")")"; then
        refuse_left_steps_unreadable_note "$name" >&2
        return 1
      fi
      steps="$(derive_steps_built "$steps")"
    fi
    [ -z "$held" ] || at[$name]="${#names[@]}"
    names+=("$name")
    standings+=("$(derive_left_standing "${fields[$DRAFT_FIELD]}" "${fields[level]}" "$held")")
    counts+=("$steps")
  done <<<"$rows"
  derive_left_lines names standings counts files at
}
