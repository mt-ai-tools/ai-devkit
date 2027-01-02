#!/usr/bin/env bash
# Where a path lies against a folder, both given as absolute paths with every
# link and `..` already resolved. Sourced, never executed.

# --- Transforms: values in, values out.

# The path from the folder given to the path given. Status 1, printing
# nothing, where the path does not lie inside the folder: the folder itself
# does not.
to_path_below() {
  local folder="$1" path="$2"
  case "$path" in
    "$folder"/?*) printf '%s\n' "${path#"$folder"/}" ;;
    *) return 1 ;;
  esac
}

# Whether the path is the folder given or lies inside it.
is_at_or_below() {
  [ "$2" = "$1" ] || to_path_below "$1" "$2" >/dev/null
}
