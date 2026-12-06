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

# --- Reads.

# Every standing brief and draft the session wrote or holds taken, one
# "<name><TAB><where it stands>" line each, in name order; nothing where there
# is none. A taken name is one line, however many files bear it. A tab parts
# the two because the lines leave the organizer, as held's do. A mark whose
# brief is gone is left out: the brief was finished, and the check shows the
# mark.
#
# Where a brief stands carries how many of its steps are built, of all it
# has, read off its Steps section, so a session ending can say how far each
# got. A draft carries none: it has no steps until it is written as a brief,
# and its text is free, so a numbered list in it would read as steps it does
# not have. A taken name borne by files in two places carries none either:
# its one line stands for both, and whose steps it would show cannot be told.
#
# Refused, with nothing printed, where an answer could leave out something the
# session left: the marks or the briefs cannot be listed, a mark's holder
# cannot be read, or a brief's writer cannot be. Either might be this session,
# and a session told it leaves nothing would end without a word about it. A
# listed brief whose file cannot be read is refused too, rather than shown as
# having no steps.
list_left_briefs() {
  local plans="$1" marks="$2" session="$3" rows row held name writer steps i built all line lines=""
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
  # Every file bearing the name is counted, the session's or not, so which of
  # them came first cannot decide whether a taken line shows a count.
  for name in "${!at[@]}"; do
    [ "${files[$name]}" -eq 1 ] || counts[${at[$name]}]=""
  done
  for i in "${!names[@]}"; do
    line="${standings[$i]}"
    if [ -n "${counts[$i]}" ]; then
      read -r built all <<<"${counts[$i]}"
      line="$(left_steps_words "$line" "$built" "$all")"
    fi
    lines+="${names[$i]}"$'\t'"$line"$'\n'
  done
  printf '%s' "$lines"
}
