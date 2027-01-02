#!/usr/bin/env bash
# What the organizer takes for the name of an entry of a collection, the
# conventions or the guidance: the name of a file directly in the
# collection's folder, without its `.md`. Sourced, never executed.

# --- Transforms.

# True if the value names a file directly in a folder: not empty, no slash, and
# no leading dot, so neither `..` nor a hidden file is ever named.
is_plain_file_name() {
  [ -n "$1" ] && [[ "$1" != */* ]] && [[ "$1" != .* ]]
}
