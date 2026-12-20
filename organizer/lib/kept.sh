#!/usr/bin/env bash
# The change notice's kept copies: for each session, a copy of every brief that
# its taken briefs name, as the turn reminder last compared it, in a folder
# named for the session's id inside the organizer's working folder. Sourced,
# never executed.
#
# A session's turn writes only under its own id, so no session ever writes
# over another's copies, and one session's turn never uses up another's
# notice.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/header.sh"
. "$(dirname "${BASH_SOURCE[0]}")/names.sh"
. "$(dirname "${BASH_SOURCE[0]}")/marks.sh"
. "$(dirname "${BASH_SOURCE[0]}")/words.sh"

# The kept copies' folder inside the organizer's working folder, beside the
# marks.
KEPT_SUBFOLDER="kept"

# --- Transforms.

# The kept copies' folder, from the organizer's working folder.
kept_dir() {
  printf '%s/%s\n' "$1" "$KEPT_SUBFOLDER"
}

# --- Reads.

# The name of every brief a session keeps a copy of, one a line; nothing where
# it keeps none. A file whose name is no brief's is never a copy: a hidden one
# is a copy still being written. Refused, on stderr with a non-zero status,
# where the session's folder stands but cannot be listed: read as empty, every
# copy would be kept again and its change never told.
list_kept_names() {
  local dir="$1/$2" f name names=""
  [ -e "$dir" ] || return 0
  if ! [ -d "$dir" ] || ! [ -r "$dir" ] || ! [ -x "$dir" ]; then
    refuse_kept_unreadable_note "$dir" >&2
    return 1
  fi
  for f in "$dir"/*; do
    [ -f "$f" ] || continue
    name="$(basename "$f")"
    is_brief_name "$name" && names+="$name"$'\n'
  done
  printf '%s' "$names"
}

# --- Writes.

# Keep a copy of a brief's file for a session, written to a hidden file and
# moved into place, so a copy is never read half-written. Refused in the
# organizer's words, with a non-zero status, where the copy cannot be put in
# place; the copy that stood stays.
keep_brief_copy() {
  local kept="$1" session="$2" brief="$3" file="$4" dir hidden
  dir="$kept/$session"
  hidden="$dir/.$brief.$$"
  if mkdir -p "$dir" 2>/dev/null && cp "$file" "$hidden" 2>/dev/null \
    && mv "$hidden" "$dir/$brief" 2>/dev/null; then
    return 0
  fi
  rm -f "$hidden" 2>/dev/null || true
  refuse_kept_unwritable_note "$dir" >&2
  return 1
}

# Remove a session's copy of one brief, where there is one. Refused in the
# organizer's words, with a non-zero status, where it cannot be removed.
forget_brief_copy() {
  local dir="$1/$2"
  rm -f "$dir/$3" 2>/dev/null && return 0
  refuse_kept_unwritable_note "$dir" >&2
  return 1
}

# Remove every copy a session keeps. Keeping none is not a failure. Copies
# that cannot be removed are named in the organizer's words with a non-zero
# status; the caller has already freed the marks, and the copies are never
# read once the session holds no brief.
free_session_copies() {
  local kept="$1" session="$2"
  is_session_id "$session" || { refuse_bad_session_note "$session" >&2; return 1; }
  rm -rf "${kept:?}/$session" 2>/dev/null && return 0
  refuse_kept_left_note "$kept/$session" >&2
  return 1
}

# Remove every copy a session keeps, where it holds no brief any more: its
# copies go with its last mark. A session that still holds a brief keeps them,
# so a change made before its next turn is still told then.
free_unheld_session_copies() {
  local marks="$1" kept="$2" session="$3" held
  local -A holder_of
  list_mark_holders "$marks" refuse_held_unreadable_note holder_of || return 1
  for held in "${holder_of[@]}"; do
    [ "$held" != "$session" ] || return 0
  done
  free_session_copies "$kept" "$session"
}
