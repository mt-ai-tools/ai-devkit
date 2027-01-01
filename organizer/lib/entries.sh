#!/usr/bin/env bash
# What the organizer takes for an entry's file of a collection, the
# conventions or the guidance: a plain file directly in the collection's
# folder, named by its name without its `.md`. Sourced, never executed.
. "$(dirname "${BASH_SOURCE[0]}")/words.sh"

# --- Transforms.

# True if the value names a file directly in a folder: not empty, no slash, and
# no leading dot, so neither `..` nor a hidden file is ever named.
is_plain_file_name() {
  [ -n "$1" ] && [[ "$1" != */* ]] && [[ "$1" != .* ]]
}

# --- Reads.

# Nothing where the name given names a plain file directly in the collection's
# folder given; a refusal on stderr, naming the folder by the folder's name
# given, and status 1 otherwise. The name is judged before any path is built from it. A link is
# refused, wherever it leads: git would commit the link itself, and one leading
# out of the folder would pass another file for an entry's.
refuse_unknown_entry() {
  local folder="$1" folder_name="$2" name="$3" file
  is_plain_file_name "$name" || { refuse_no_entry_note "$name" "$folder_name" "$folder" >&2; return 1; }
  file="$folder/$name.md"
  [ ! -L "$file" ] && [ -f "$file" ] || { refuse_no_entry_note "$name" "$folder_name" "$folder" >&2; return 1; }
}
