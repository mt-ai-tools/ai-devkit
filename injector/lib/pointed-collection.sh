#!/usr/bin/env bash
# Whether a pointer step names a collection's folder, says nothing or fails
# — in one place, so no two pointers can decide it differently. Sourced,
# never executed.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/collection.sh"

# Names the folder with the lines handed in, after a blank line, where it
# holds entries. Says nothing where no folder is configured or none is
# there: a project without the collection has nothing to point at, and a
# line saying so every turn is noise, not policy. Says nothing too where
# the folder holds no entries: it is a collection not started yet, and
# pointing an agent at it would promise entries that are not there. A
# folder that is there but cannot be listed fails with the reader's reason
# on stderr and status 2: staying silent would drop the collection from
# every turn with nothing to show why.
point_at_collection() {
  local dir="$1" found=0
  shift
  collection_has_entries "$dir" || found=$?
  [ "$found" -ne 1 ] || return 0
  [ "$found" -eq 0 ] || return 2
  echo
  printf '%s\n' "$@"
}
