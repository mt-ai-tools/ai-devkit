# shellcheck shell=bash
# The one list of shared and locked paths. A shared path exists once, in the
# project's one folder, and no session's copy holds it. A locked path is held
# by every copy, and a session may not edit it freely. The make of a
# session's copy, the guard and Claude Code's settings each read this list,
# so the three agree on every path. Expects the kit's config reader and the
# Claude files library sourced.

# What a row's path is, and whether its edits wait for the operator or it is
# written freely.
WORKPLACE_SHARED_PATH=shared
WORKPLACE_LOCKED_PATH=locked
WORKPLACE_EDITS_WAIT=waits
WORKPLACE_EDITS_FREE=free

# --- Transforms: values in, values out.

# The path from the root given to the path given, both absolute and real.
# Status 1, printing nothing, where the path is not inside the root: the root
# itself is not inside it.
to_path_inside() {
  local root="$1" path="$2"
  case "$path" in
    "$root"/?*) printf '%s\n' "${path#"$root"/}" ;;
    *) return 1 ;;
  esac
}

# One row of the list: what its path is, whether its edits wait, and the
# path from the project's root. The path stands last, so a path that holds a
# space is read whole.
to_workplace_row() {
  printf '%s %s %s\n' "$1" "$2" "$3"
}

# Whether a kept thing's edits wait, from what the config reader calls it.
# Status 1 for a thing it calls neither a text nor a working folder, so a new
# kind of kept thing is never written freely unseen.
to_kept_edits() {
  case "$1" in
    "$CONFIG_KEPT_TEXT") printf '%s\n' "$WORKPLACE_EDITS_WAIT" ;;
    "$CONFIG_KEPT_WORKING_FOLDER") printf '%s\n' "$WORKPLACE_EDITS_FREE" ;;
    *) return 1 ;;
  esac
}

# --- Reads: they look at the world and change nothing.

# The kit's own folder, as a path from the root of the kit's repository: the
# project, or the copy the kit runs in, which lays the kit at the same path.
# Refused with the finder's reason where the kit lies in no repository.
find_kit_folder() {
  local repository
  repository="$(find_kit_repository)" || {
    kit_project_no_repository_note "$KIT_PROJECT_KIT_DIR" >&2
    return 1
  }
  repository="$(realpath -m -- "$repository")" || return 1
  to_path_inside "$repository" "$KIT_PROJECT_KIT_DIR"
}

# The path from the project's root to the path a setting names, judged by
# where it really lies: links and `..` resolved, and a default that does not
# stand yet read as it would stand. Status 1, printing nothing, where it lies
# outside the project, as no copy could hold it, or inside the kit's own
# folder, which is a row of its own. In a copy, the kit's own setting values
# lie in the copy, outside the project, so they too are in no row.
find_project_path_outside_kit() {
  local root="$1" kit_folder="$2" value="$3" real path
  real="$(realpath -m -- "$value")" || return 1
  path="$(to_path_inside "$root" "$real")" || return 1
  case "$path" in
    "$kit_folder" | "$kit_folder"/*) return 1 ;;
  esac
  printf '%s\n' "$path"
}

# Prints the list, one row per line, as to_workplace_row writes it: the
# kit's own folder, Claude Code's own files and the project's push command
# locked; the config file and each kept thing shared. Where the kit's
# settings cannot be read, the reader's own line is the refusal, and nothing
# is printed.
#
# The kit's own commands that run outside the fence lie inside the kit's own
# folder, so only the project's push command can be a row of its own.
list_workplace_paths() {
  local root values kit_folder name row key kind value path role edits
  local locked="" shared=""
  root="$(get_project_root)" || return 1
  root="$(realpath -m -- "$root")" || return 1
  values="$(list_config_values)" || return 1
  kit_folder="$(find_kit_folder)" || return 1
  locked+="$(to_workplace_row "$WORKPLACE_LOCKED_PATH" "$WORKPLACE_EDITS_WAIT" "$kit_folder")"$'\n'
  local names
  names="$(list_claude_files)"
  while IFS= read -r name; do
    locked+="$(to_workplace_row "$WORKPLACE_LOCKED_PATH" "$WORKPLACE_EDITS_WAIT" "$name")"$'\n'
  done <<<"$names"
  shared+="$(to_workplace_row "$WORKPLACE_SHARED_PATH" "$WORKPLACE_EDITS_WAIT" "$CONFIG_FILE_NAME")"$'\n'
  while IFS= read -r row; do
    key="${row%%"$CONFIG_US"*}"
    row="${row#*"$CONFIG_US"}"
    kind="${row%%"$CONFIG_US"*}"
    value="${row#*"$CONFIG_US"}"
    if [ "$key" = AIDK_WORKPLACE_PUSH ]; then
      path="$(find_project_path_outside_kit "$root" "$kit_folder" "$value")" || continue
      locked+="$(to_workplace_row "$WORKPLACE_LOCKED_PATH" "$WORKPLACE_EDITS_WAIT" "$path")"$'\n'
    elif [ "$kind" = "$CONFIG_KIND_KEPT" ]; then
      role="$(config_kept_role_of "$key")"
      edits="$(to_kept_edits "$role")" || return 1
      path="$(find_project_path_outside_kit "$root" "$kit_folder" "$value")" || continue
      shared+="$(to_workplace_row "$WORKPLACE_SHARED_PATH" "$edits" "$path")"$'\n'
    fi
  done <<<"$values"
  printf '%s%s' "$locked" "$shared"
}
