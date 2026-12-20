#!/usr/bin/env bash
# What the organizer takes for a convention's file: a plain file directly in
# the conventions folder, named by its name without its `.md`. Sourced, never
# executed.
. "$(dirname "${BASH_SOURCE[0]}")/words.sh"

# --- Transforms.

# True if the value names a file directly in a folder: not empty, no slash, and
# no leading dot, so neither `..` nor a hidden file is ever named.
is_plain_file_name() {
  [ -n "$1" ] && [[ "$1" != */* ]] && [[ "$1" != .* ]]
}

# --- Reads.

# Nothing where the name given names a plain file directly in the conventions
# folder given; a refusal on stderr and status 1 otherwise. The name is judged
# before any path is built from it. A link is refused, wherever it leads: git
# would commit the link itself, and one leading out of the folder would pass
# another file for a convention's.
refuse_unknown_convention() {
  local conventions="$1" name="$2" file
  is_plain_file_name "$name" || { refuse_no_convention_note "$name" "$conventions" >&2; return 1; }
  file="$conventions/$name.md"
  [ ! -L "$file" ] && [ -f "$file" ] || { refuse_no_convention_note "$name" "$conventions" >&2; return 1; }
}
