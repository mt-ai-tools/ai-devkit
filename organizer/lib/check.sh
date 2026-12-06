#!/usr/bin/env bash
# The header check: every way a brief's header can be wrong, every way the
# briefs folder can hold a file or folder outside its levels, and every mark
# naming a brief that is gone. Sourced, never executed.
#
# A problem travels as "<brief><US><line>", the line being the words shown to
# the operator. A brief with any problem is broken, and a broken brief is never
# offered as ready: what the check cannot vouch for is refused, per brief, so
# one bad header does not hide the rest of the folder. A mark's problem carries
# no brief where the brief it names is not there to be broken, and so does a
# folder that is no level.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/header.sh"
. "$(dirname "${BASH_SOURCE[0]}")/names.sh"
. "$(dirname "${BASH_SOURCE[0]}")/levels.sh"
. "$(dirname "${BASH_SOURCE[0]}")/flow-list.sh"
. "$(dirname "${BASH_SOURCE[0]}")/places.sh"
. "$(dirname "${BASH_SOURCE[0]}")/briefs.sh"
. "$(dirname "${BASH_SOURCE[0]}")/marks.sh"
. "$(dirname "${BASH_SOURCE[0]}")/words.sh"

# --- Transforms.

# One problem row: the brief, then the line the note function named prints,
# called with the arguments after it.
problem_row() {
  printf '%s%s' "$1" "$HEADER_US"
  "${@:2}"
}

# Level names handed in, as one line for the operator to read.
format_level_names() {
  local joined
  printf -v joined '%s, ' "$@"
  printf '%s' "${joined%, }"
}

# Every level with what it means, as one line for the operator to read, read
# off the kit's level list. Parted by semicolons, since a meaning may hold a
# comma. Where a level is refused, this is where the operator learns what the
# levels mean: the README names the folders and leaves their meanings here.
format_level_meanings() {
  local joined entry
  for entry in "${BRIEF_LEVELS[@]}"; do
    joined+="${entry%%=*} (${entry#*=}); "
  done
  printf '%s' "${joined%; }"
}

# What is wrong with one brief's row, judged alone: its name, lying in no
# level, a field missing or not in form, an after entry that is no name, a
# path that leaves the root, a writer that is no session id. A summary written
# as a folded block is refused, for the reason is_folded_marker gives.
#
# A file in no level is a problem rather than a brief allowed beside the
# levels: a folder holds files or folders, never a mix, and a pile let lie
# there grows back into the unsorted list the levels replace. A draft is held
# to its summary and its level alone: it is an item not yet written out, which
# has no after, touches or creates to judge until the operator's yes makes it
# a brief. A draft may lie in any level: it is work written short, the plan of
# big work or small work on its own, and either can be wanted at any priority.
# One in no level is a problem already.
derive_brief_problems() {
  local name summary draft writer level field value items item list
  local -A fields
  parse_brief_row "$1" fields || return 1
  name="${fields[name]}"
  summary="${fields[summary]}"
  draft="${fields[$DRAFT_FIELD]}"
  writer="${fields[$WRITER_FIELD]}"
  level="${fields[level]}"
  is_brief_name "$name" || problem_row "$name" problem_bad_name_note "$name"
  [ -n "$level" ] || problem_row "$name" problem_in_no_level_note "$name"
  if [ -z "$summary" ]; then
    problem_row "$name" problem_missing_field_note "$name" summary
  elif is_folded_marker "$summary"; then
    problem_row "$name" problem_folded_summary_note "$name"
  fi
  if [ -n "$writer" ] && ! is_session_id "$writer"; then
    problem_row "$name" problem_bad_writer_note "$name" "$writer"
  fi
  if is_draft_value "$draft"; then
    return 0
  fi
  # Any other value fails closed: whether `draft: yes` meant a draft or a brief
  # cannot be told, and read as a brief it would be offered as work. Its other
  # fields are not judged here: a missing after or touches would assume the
  # brief reading nobody chose, and bury the one line that needs fixing.
  if [ -n "$draft" ]; then
    problem_row "$name" problem_bad_draft_value_note "$name" "$draft"
    return 0
  fi
  for field in after touches creates; do
    value="${fields[$field]}"
    if [ -z "$value" ]; then
      problem_row "$name" problem_missing_field_note "$name" "$field"
      continue
    fi
    if ! items="$(parse_flow_list "$value")"; then
      problem_row "$name" problem_not_a_list_note "$name" "$field"
      continue
    fi
    list=()
    IFS=, read -ra list <<<"$items"
    for item in "${list[@]}"; do
      if [ "$field" = after ]; then
        is_brief_name "$item" || problem_row "$name" problem_bad_after_name_note "$name" "$item"
      else
        is_inside_root_path "$item" || problem_row "$name" problem_path_outside_note "$name" "$field" "$item"
      fi
    done
  done
}

# Every after entry, across the rows, that is a name but names no brief among
# them. A missing name is always a problem and never read as built: finishing a
# brief takes its name out of every after list, so one still there is a typo or
# an edit gone wrong, and reading it as done would offer blocked work as ready.
# A draft's after list is never judged; derive_brief_problems says why.
derive_missing_after_problems() {
  local rows="$1" names row name items item list
  local -A fields
  names="$(derive_brief_names "$rows")" || return 1
  names="${names//$'\n'/,}"
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    parse_brief_row "$row" fields || return 1
    name="${fields[name]}"
    [ -n "$name" ] || continue
    ! is_draft_value "${fields[$DRAFT_FIELD]}" || continue
    items="$(parse_flow_list "${fields[after]}")" || continue
    list=()
    IFS=, read -ra list <<<"$items"
    for item in "${list[@]}"; do
      is_brief_name "$item" || continue
      has_list_item "$names" "$item" && continue
      problem_row "$name" problem_after_missing_note "$name" "$item"
    done
  done <<<"$rows"
}

# The names of every brief on a cycle of after entries, each once, in the
# order the rows came in. A cycle can never start, so each brief on it is
# reported rather than only the first found, and none of them is offered. A
# draft's after list is read as empty, since it is never judged.
derive_cycle_names() {
  local rows="$1" row name items afters=""
  local -A fields
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    parse_brief_row "$row" fields || return 1
    name="${fields[name]}"
    [ -n "$name" ] || continue
    items="$(parse_flow_list "${fields[after]}")" || items=""
    ! is_draft_value "${fields[$DRAFT_FIELD]}" || items=""
    afters+="$name$HEADER_US$items"$'\n'
  done <<<"$rows"
  [ -n "$afters" ] || return 0
  awk -F "$HEADER_US" '
    { count++; name[count] = $1; known[$1] = 1; after[count] = $2 }
    END {
      for (i = 1; i <= count; i++) {
        n = split(after[i], wants, ",")
        for (k = 1; k <= n; k++) if (wants[k] in known) reach[name[i], wants[k]] = 1
      }
      # Which brief leads to which, closed over every step (Warshall); a brief
      # that leads back to itself sits on a cycle.
      for (k = 1; k <= count; k++)
        for (i = 1; i <= count; i++) {
          if (!((name[i], name[k]) in reach)) continue
          for (j = 1; j <= count; j++)
            if ((name[k], name[j]) in reach) reach[name[i], name[j]] = 1
        }
      for (i = 1; i <= count; i++) if ((name[i], name[i]) in reach) print name[i]
    }
  ' <<<"${afters%$'\n'}"
}

# A problem row for every brief on a cycle.
derive_cycle_problems() {
  local names name
  names="$(derive_cycle_names "$1")" || return 1
  while IFS= read -r name; do
    [ -n "$name" ] || continue
    problem_row "$name" problem_cycle_note "$name"
  done <<<"$names"
}

# A problem row for every name found in more than one level, naming each, in
# the order the rows came in. Operations address a brief by name alone, so
# with two files under one name they could not tell which was meant. A file
# in no level is left out: it is never found by name, and is a problem of its
# own already.
derive_name_in_levels_problems() {
  local rows="$1" row name level order=()
  local -A levels_of fields
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    parse_brief_row "$row" fields || return 1
    name="${fields[name]}"
    level="${fields[level]}"
    [ -n "$name" ] && [ -n "$level" ] || continue
    [ -n "${levels_of[$name]+found}" ] || order+=("$name")
    levels_of[$name]+="${levels_of[$name]:+, }$level"
  done <<<"$rows"
  for name in "${order[@]}"; do
    [[ "${levels_of[$name]}" == *", "* ]] || continue
    problem_row "$name" problem_name_in_levels_note "$name" "${levels_of[$name]}"
  done
}

# What is wrong with each mark: one naming no brief among the names given, or
# one whose lines are not a session and a since. The second is a problem of
# the brief it names too: nobody can say whether that brief is taken, so it is
# not offered as ready until the mark is freed.
derive_mark_problems() {
  local marks="$1" names="$2" brief session since
  while IFS="$HEADER_US" read -r brief session since; do
    [ -n "$brief" ] || continue
    if ! is_brief_name "$brief" || ! has_list_item "$names" "$brief"; then
      problem_row "" problem_mark_orphan_note "$brief"
    elif ! is_readable_mark "$session" "$since"; then
      problem_row "$brief" problem_mark_unreadable_note "$brief"
    fi
  done <<<"$marks"
}

# --- Reads.

# Every touches path that does not exist under the root, and every creates
# path whose folder does not. A path leaving the root is never looked at: it
# is already a problem, and looking would answer a question about a file the
# brief has no business naming. A draft names no places that are judged.
list_place_problems() {
  local rows="$1" root="$2" row name items item list
  local -A fields
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    parse_brief_row "$row" fields || return 1
    name="${fields[name]}"
    [ -n "$name" ] || continue
    ! is_draft_value "${fields[$DRAFT_FIELD]}" || continue
    if items="$(parse_flow_list "${fields[touches]}")"; then
      list=()
      IFS=, read -ra list <<<"$items"
      for item in "${list[@]}"; do
        is_inside_root_path "$item" || continue
        [ -e "$root/$item" ] || problem_row "$name" problem_touches_missing_note "$name" "$item"
      done
    fi
    if items="$(parse_flow_list "${fields[creates]}")"; then
      list=()
      IFS=, read -ra list <<<"$items"
      for item in "${list[@]}"; do
        is_inside_root_path "$item" || continue
        [ -d "$root/$(dirname "$item")" ] || problem_row "$name" problem_creates_folder_missing_note "$name" "$item"
      done
    fi
  done <<<"$rows"
}

# Every problem of the briefs' rows, grouped by brief in name order. A part
# that fails refuses the whole, with a non-zero status: its problems would be
# missing, and a brief with problems nobody found is offered as ready. Each
# part's status is checked here, since the callers run this where a failure
# does not stop the shell.
list_brief_problems() {
  local rows="$1" root="$2" row part found=""
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    part="$(derive_brief_problems "$row")" || return 1
    found+="${part:+$part$'\n'}"
  done <<<"$rows"
  part="$(derive_missing_after_problems "$rows")" || return 1
  found+="${part:+$part$'\n'}"
  part="$(derive_name_in_levels_problems "$rows")" || return 1
  found+="${part:+$part$'\n'}"
  part="$(derive_cycle_problems "$rows")" || return 1
  found+="${part:+$part$'\n'}"
  part="$(list_place_problems "$rows" "$root")" || return 1
  found+="${part:+$part$'\n'}"
  [ -n "$found" ] || return 0
  LC_ALL=C sort -s -t "$HEADER_US" -k1,1 <<<"${found%$'\n'}"
}

# Every problem in the briefs folder and the marks folder: each folder that
# is no level first, then the briefs' grouped by brief in name order, the
# marks' after them. A folder that is no level is never looked into: what it
# holds is in no level, and a typo in its name would otherwise show as a level
# of its own. A marks folder that cannot be read is one problem naming no
# brief, shown in place of the marks' own: what a mark says cannot be told
# when the marks cannot be read.
list_problems() {
  local plans="$1" root="$2" marks="$3" rows names levels mark_rows folders folder found
  rows="$(list_brief_rows "$plans")" || return 1
  names="$(derive_brief_names "$rows")" || return 1
  names="${names//$'\n'/,}"
  folders="$(list_unknown_level_folders "$plans")" || return 1
  levels="$(format_level_names "${BRIEF_LEVEL_NAMES[@]}")"
  while IFS= read -r folder; do
    [ -n "$folder" ] || continue
    problem_row "" problem_unknown_level_folder_note "$folder" "$levels"
  done <<<"$folders"
  if ! found="$(list_brief_problems "$rows" "$root")"; then
    refuse_check_unfinished_note >&2
    return 1
  fi
  [ -z "$found" ] || printf '%s\n' "$found"
  if mark_rows="$(list_mark_rows "$marks" 2>/dev/null)"; then
    derive_mark_problems "$mark_rows" "$names"
  else
    problem_row "" problem_marks_unreadable_note "$marks"
  fi
}

# Every problem's line, as list_problems found them; the status is non-zero
# where there is any, so a caller can tell a clean folder from one that needs
# fixing without reading the words.
list_problem_lines() {
  local problems
  problems="$(list_problems "$1" "$2" "$3")" || return 1
  [ -n "$problems" ] || return 0
  cut -d "$HEADER_US" -f 2- <<<"$problems"
  return 1
}
