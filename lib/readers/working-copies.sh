#!/usr/bin/env bash
# The working copies' place: the folder where a session's working copies of
# the shared files lie, and a working copy's path in it. Sourced, never
# executed.

. "$(dirname "${BASH_SOURCE[0]}")/config.sh"
. "$(dirname "${BASH_SOURCE[0]}")/real-paths.sh"

# The folder inside the organizer's working folder that holds one place for
# each session's id.
WORKING_COPIES_SUBFOLDER="working-copies"

# --- The words a refusal hands the operator, in one place, so the suite
# asserts the wiring rather than the wording.

working_copies_outside_note() {
  printf 'The organizer'\''s working folder, %s, lies outside the project at %s, so no working copy can lie in it.\n' "$1" "$2"
}

# --- Transforms: values in, values out.

# A working copy's path: the file's own path from the project's root, laid
# under the place.
to_working_copy_path() {
  printf '%s/%s\n' "${1%/}" "$2"
}

# --- Reads: they look at the world and change nothing.

# The path from the project's root to the folder that holds every session's
# place: the organizer's working folder, judged by where it really lies, then
# the fixed folder. Refused with words on stderr and status 1 where the
# settings cannot be read, or where the working folder lies outside the
# project: a place laid under a copy would then lie outside the copy too.
find_working_copies_path() {
  local root organizer real below
  root="$(get_project_root)" || return 1
  root="$(realpath -m -- "$root")" || return 1
  organizer="$(get_config_path AIDK_ORGANIZER)" || return 1
  real="$(realpath -m -- "$organizer")" || return 1
  below="$(to_path_below "$root" "$real")" || {
    working_copies_outside_note "$organizer" "$root" >&2
    return 1
  }
  printf '%s/%s\n' "$below" "$WORKING_COPIES_SUBFOLDER"
}

# The working copies' place of the session whose id is given, laid under the
# folder the session works in, as the finder of that folder hands it out.
# Refused as find_working_copies_path refuses. The id is laid into the path
# as given, so the caller holds it to the session id's pattern first.
find_working_copies_place() {
  local folder="$1" id="$2" path
  path="$(find_working_copies_path)" || return 1
  printf '%s/%s/%s\n' "${folder%/}" "$path" "$id"
}
