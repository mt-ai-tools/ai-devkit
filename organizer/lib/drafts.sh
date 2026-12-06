#!/usr/bin/env bash
# The drafts: items not yet written out as briefs, each in its level. The list
# counts them and the drafts command lists them in full, both from the rows
# picked here, so a count and the listing beside it never disagree but where
# the list leaves out a draft it shows as taken. Sourced, never executed.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/header.sh"
. "$(dirname "${BASH_SOURCE[0]}")/names.sh"
. "$(dirname "${BASH_SOURCE[0]}")/flow-list.sh"
. "$(dirname "${BASH_SOURCE[0]}")/briefs.sh"
. "$(dirname "${BASH_SOURCE[0]}")/check.sh"
. "$(dirname "${BASH_SOURCE[0]}")/words.sh"

# --- Transforms.

# The drafts among the rows, in level order and by name within a level,
# leaving out every one the check found a problem with, as the list leaves out
# every broken brief: what the check cannot vouch for is shown among the
# problems and nowhere else. A draft in no level is one of those. A third
# argument, comma-joined names, leaves those drafts out too: the list shows a
# taken draft among the taken, and counting it as well would say it twice.
derive_draft_rows() {
  local problems="$1" rows="$2" left_out="${3:-}" broken ordered row name
  local -A fields
  broken="$(cut -d "$HEADER_US" -f 1 <<<"$problems")" || return 1
  broken="${broken//$'\n'/,}"
  ordered="$(with_level_order "$rows")" || return 1
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    parse_brief_row "$row" fields || return 1
    name="${fields[name]}"
    is_draft_value "${fields[$DRAFT_FIELD]}" || continue
    has_list_item "$broken" "$name" && continue
    has_list_item "$left_out" "$name" && continue
    printf '%s\n' "$row"
  done <<<"$ordered"
}

# One line per draft, from the rows derive_draft_rows picked; given a level,
# only that level's.
format_drafts() {
  local rows="$1" only="${2:-}" row
  local -A fields
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    parse_brief_row "$row" fields || return 1
    [ -n "${fields[name]}" ] || continue
    [ -z "$only" ] || [ "${fields[level]}" = "$only" ] || continue
    drafts_line "${fields[name]}" "${fields[level]}" "${fields[summary]}"
  done <<<"$rows"
}

# --- Reads.

# Every draft in full, or a level's alone where one is given: name, level and
# summary, in level order and by name within a level. A level handed in is
# judged before anything is built from it, as every level is, so a value such
# as `../x` is refused as no level rather than looked for; an empty one is
# refused too, never read as all. The status
# is non-zero where the check found any problem, as the list's is, since a
# draft it found one with is left out here; a line on stderr says so and where
# the problems are shown, since this command shows none of them.
list_drafts() {
  local plans="$1" root="$2" marks="$3" only="" meanings problems rows drafts
  if [ "$#" -ge 4 ]; then
    only="$4"
    if ! is_level_name "$only"; then
      meanings="$(format_level_meanings)"
      refuse_bad_level_note "$only" "$meanings" >&2
      return 1
    fi
  fi
  problems="$(list_problems "$plans" "$root" "$marks")" || return 1
  rows="$(list_brief_rows "$plans")" || return 1
  if ! drafts="$(derive_draft_rows "$problems" "$rows")"; then
    refuse_drafts_unfinished_note >&2
    return 1
  fi
  format_drafts "$drafts" "$only"
  [ -n "$problems" ] || return 0
  drafts_problems_note >&2
  return 1
}
