#!/usr/bin/env bash
# The format of a rule or shape entry, in one place: an entry's header holds
# `enforce:`, `work:` and `summary:`; the digest reads `enforce:` and
# `summary:` through the kit's shared header reader. Sourced, never executed.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/header.sh"

# The field separator for entry rows. It is the header reader's own, not one of
# this file's: a row is the name joined to what that reader hands back, so any
# other separator would split the row in the wrong places.
ENTRY_US="$HEADER_US"

# One entry's frontmatter as "<name><ENTRY_US><tags><ENTRY_US><summary>". A
# missing field comes back empty rather than dropping the row, so the caller
# decides what to do about it. A file that cannot be read is refused with a
# non-zero status instead: read as empty, it would pass for an entry with no
# frontmatter, and its text would never reach anyone.
entry_frontmatter_row() {
  local f="$1" name fields
  name="${f##*/}"
  fields="$(read_header_fields "$f" enforce summary)" || return 1
  printf '%s%s%s\n' "${name%.md}" "$ENTRY_US" "$fields"
}
