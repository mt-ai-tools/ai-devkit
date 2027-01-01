#!/usr/bin/env bash
# The change notice: each turn, a session holding a brief is told which of the
# briefs that its taken briefs name changed, and where, since the last turn
# compared them. Sourced, never executed.
#
# The kit cannot see what a session reads, so "since you last read it" means
# since the turn that kept the copy. A brief seen for the first time is kept
# and nothing is said; one that differs from its copy is told once, and its
# new text kept.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/header.sh"
. "$(dirname "${BASH_SOURCE[0]}")/names.sh"
. "$(dirname "${BASH_SOURCE[0]}")/briefs.sh"
. "$(dirname "${BASH_SOURCE[0]}")/marks.sh"
. "$(dirname "${BASH_SOURCE[0]}")/kept.sh"
. "$(dirname "${BASH_SOURCE[0]}")/sections.sh"
. "$(dirname "${BASH_SOURCE[0]}")/words.sh"

# --- Transforms.

# The words for each changed part, as read_changed_sections hands them in on
# stdin, joined into one list.
derive_notice_places() {
  local kind value places=()
  while IFS="$HEADER_US" read -r kind value; do
    case "$kind" in
      header) places+=("$(notice_header_words)") ;;
      heading) places+=("$(notice_heading_words "$value")") ;;
      decision) places+=("$(notice_decision_words "$value")") ;;
      step) places+=("$(notice_step_words "$value")") ;;
    esac
  done
  notice_places_words "${places[@]}"
}

# --- Reads.

# The names given, space-parted, that the files given name: each name that
# stands in their text as a whole word, one a line, in the order the names
# came. A word is a run of letters, digits, underscores and hyphens, so a
# name that only opens a longer name (`role` in `role-sets`) is not named.
# The header is text too, so a name in the after list is named the same way.
# Refused with awk's non-zero status where a file cannot be read.
read_named_briefs() {
  local names="$1"
  shift
  awk -v names="$names" '
    BEGIN {
      count = split(names, list, " ")
      for (i = 1; i <= count; i++) wanted[list[i]] = 1
    }
    {
      gsub(/[^A-Za-z0-9_-]+/, " ")
      n = split($0, words, " ")
      for (i = 1; i <= n; i++)
        if (words[i] in wanted) found[words[i]] = 1
    }
    END {
      for (i = 1; i <= count; i++)
        if (list[i] in found) print list[i]
    }
  ' "$@"
}

# --- Runs.

# Tell a session of every brief that its taken briefs name and that changed
# since its last turn: one line each, in name order, and the new text kept. A
# brief named for the first time is kept, and nothing is said. A brief once
# kept and now gone is told as gone, once. A copy of a brief no longer named
# is let go without a word. A session holding no brief is told nothing.
#
# Refused, on stderr with a non-zero status, where what changed cannot be
# told: the marks or the briefs folder cannot be read, a brief to read cannot
# be read, a name to compare stands in two places, or a copy cannot be kept.
# Each line is said before its copy is kept, so a copy that cannot be kept
# leaves its change to be told again rather than lost.
tell_changed_briefs() {
  local plans="$1" marks="$2" kept="$3" session="$4"
  local entries level f name brief held_names kept_names named candidates="" changes places
  local -a held_files=()
  local -A holder_of file_of places_of is_held=() is_named is_kept
  is_session_id "$session" || { refuse_bad_session_note "$session" >&2; return 1; }
  list_mark_holders "$marks" refuse_held_unreadable_note holder_of || return 1
  entries="$(list_brief_entries "$plans")" || return 1
  while IFS="$HEADER_US" read -r level f; do
    [ -n "$f" ] || continue
    name="$(basename "$f" .md)"
    is_brief_name "$name" || continue
    file_of[$name]="$f"
    places_of[$name]=$((${places_of[$name]:-0} + 1))
  done <<<"$entries"

  held_names="$(printf '%s\n' "${!holder_of[@]}" | LC_ALL=C sort)"
  while IFS= read -r brief; do
    [ -n "$brief" ] && [ "${holder_of[$brief]}" = "$session" ] || continue
    is_held[$brief]=1
    [ "${places_of[$brief]:-0}" -gt 0 ] || continue
    if [ "${places_of[$brief]}" -gt 1 ]; then
      refuse_notice_name_twice_note "$brief" >&2
      return 1
    fi
    held_files+=("${file_of[$brief]}")
  done <<<"$held_names"
  [ "${#is_held[@]}" -gt 0 ] || return 0

  # Every brief and draft of the folder may be named, but none the session
  # holds: a change there is its own work.
  for name in $(printf '%s\n' "${!file_of[@]}" | LC_ALL=C sort); do
    [ -n "${is_held[$name]:-}" ] || candidates+="$name "
  done
  named=""
  if [ "${#held_files[@]}" -gt 0 ] && [ -n "$candidates" ]; then
    if ! named="$(read_named_briefs "$candidates" "${held_files[@]}" 2>/dev/null)"; then
      refuse_notice_held_unreadable_note "$session" >&2
      return 1
    fi
  fi
  while IFS= read -r name; do
    [ -n "$name" ] && is_named[$name]=1
  done <<<"$named"
  kept_names="$(list_kept_names "$kept" "$session")" || return 1
  while IFS= read -r name; do
    [ -n "$name" ] && is_kept[$name]=1
  done <<<"$kept_names"

  for name in $(printf '%s\n' "${!is_named[@]}" "${!is_kept[@]}" | LC_ALL=C sort -u); do
    if [ "${places_of[$name]:-0}" -eq 0 ]; then
      turn_gone_note "$name"
      forget_brief_copy "$kept" "$session" "$name" || return 1
      continue
    fi
    if [ "${places_of[$name]}" -gt 1 ]; then
      refuse_notice_name_twice_note "$name" >&2
      return 1
    fi
    if [ -z "${is_named[$name]:-}" ]; then
      forget_brief_copy "$kept" "$session" "$name" || return 1
      continue
    fi
    if [ -n "${is_kept[$name]:-}" ]; then
      if ! changes="$(read_changed_sections "$kept/$session/$name" "${file_of[$name]}" 2>/dev/null)"; then
        refuse_notice_unreadable_note "$name" >&2
        return 1
      fi
      [ -n "$changes" ] || continue
      places="$(derive_notice_places <<<"$changes")"
      turn_changed_note "$name" "$places"
    fi
    keep_brief_copy "$kept" "$session" "$name" "${file_of[$name]}" || return 1
  done
}
