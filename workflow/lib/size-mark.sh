#!/usr/bin/env bash
# The mark that a session has been given its size note, in one place: the
# compact hook writes it, and deletes it once the session measures short
# again. Sourced, never executed.

# Where a session's mark is kept: an empty file, whose being there is the
# mark. Under the machine's temporary folder: it matters only while the
# session runs, and a mark lost to a restart only gives the note once more.
# A session id that is not plainly a name is refused rather than built into
# a path.
size_mark() {
  [[ "$1" =~ ^[A-Za-z0-9_-]+$ ]] || return 1
  printf '%s/ai-devkit-size-notes/%s' "${TMPDIR:-/tmp}" "$1"
}
