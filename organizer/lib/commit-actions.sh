#!/usr/bin/env bash
# The organizer's actions that only commit: each writes no file, and commits a
# shared record that a session edited with its own tools. Each runs under the
# organizer's one lock, through run_organizer_action, as the actions that
# write do. Sourced, never executed.
#
# None writes the file itself: the host shows the operator a session's own
# edit before it is made, where an edit behind the organizer's command would
# show only the command line.
. "$(dirname "${BASH_SOURCE[0]}")/actions.sh"
. "$(dirname "${BASH_SOURCE[0]}")/steps.sh"
. "$(dirname "${BASH_SOURCE[0]}")/entries.sh"

# --- Reads.

# Nothing where the message given can stand as one line of a commit's subject;
# a refusal on stderr and status 1 otherwise. It is held to what a header's one
# line may hold: a line break would add lines of the session's own to the
# commit, under the organizer's subject.
refuse_bad_commit_message() {
  is_header_line_value "$1" || { refuse_commit_message_note >&2; return 1; }
}

# --- Writes.

# Commit a brief for one of its steps, built, once the session has written the
# step's built mark into it. Refused, committing nothing, where the step holds
# no built mark, by the organizer's own reading of built marks, or the brief
# has no step of that number.
built_action() {
  local plans="$1" root="$2" brief="$3" step="$4" file section status=0 subject
  refuse_unknown_brief "$plans" "$brief" || return 1
  file="$(find_brief_file "$plans" "$brief")"
  if ! section="$(read_steps_section "$file" 2>/dev/null)"; then
    refuse_steps_unreadable_note "$brief" "$step" >&2
    return 1
  fi
  derive_step_built "$section" "$step" || status=$?
  case "$status" in
    0) ;;
    1) refuse_step_unbuilt_note "$brief" "$step" >&2; return 1 ;;
    *) refuse_no_step_note "$brief" "$step" >&2; return 1 ;;
  esac
  subject="$(commit_built_subject "$brief" "$step")"
  commit_asked_briefs "$plans" "$root" "$subject" "$brief"
}

# Commit a brief that was written or rewritten whole, wherever it now lies and
# wherever it lay, with every brief whose after list names it.
rewrite_action() {
  local plans="$1" root="$2" brief="$3" message="$4" listed path subject
  local -a names=("$brief")
  refuse_bad_commit_message "$message" || return 1
  refuse_unknown_brief "$plans" "$brief" || return 1
  listed="$(list_waiter_files "$plans" "$brief")" || return 1
  while IFS= read -r path; do
    [ -z "$path" ] || names+=("$(basename "$path" .md)")
  done <<<"$listed"
  subject="$(commit_rewrite_subject "$brief" "$message")"
  commit_asked_briefs "$plans" "$root" "$subject" "${names[@]}"
}

# Commit the briefs named as they stand, a removal not yet committed among
# them. Refused, committing nothing, where a name stands nowhere in the
# briefs folder and git tracks none by it.
save_action() {
  local plans="$1" root="$2" message="$3" name names subject
  shift 3
  refuse_bad_commit_message "$message" || return 1
  for name in "$@"; do
    is_brief_name "$name" || { refuse_bad_name_note "$name" >&2; return 1; }
    is_kept_brief_name "$plans" "$root" "$name" || { refuse_no_kept_brief_note "$name" >&2; return 1; }
  done
  names="$(format_record_names "$@")"
  subject="$(commit_save_subject "$names" "$message")"
  commit_asked_briefs "$plans" "$root" "$subject" "$@"
}

# Commit the files named of a collection, the conventions or the guidance, as
# they stand. Takes the collection's folder, the folder's name for the notes,
# the collection's word for the subject, the root, the message, then the
# names, a removal not yet committed among them. Refused, committing
# nothing, where a name is no file of the collection's folder and git tracks
# none by it.
collection_action() {
  local folder="$1" folder_name="$2" word="$3" root="$4" message="$5"
  local name names subject status=0
  shift 5
  refuse_bad_commit_message "$message" || return 1
  for name in "$@"; do
    is_plain_file_name "$name" && is_kept_entry_name "$folder" "$root" "$name" \
      || { refuse_no_entry_note "$name" "$folder_name" "$folder" >&2; return 1; }
  done
  names="$(format_record_names "$@")"
  subject="$(commit_collection_subject "$names" "$word" "$message")"
  commit_entry_paths "$folder" "$folder_name" "$root" "$subject" "$@" || status=$?
  say_unchanged "$status" "$names"
}

# Commit the config file as it stands, its removal included.
setting_action() {
  local root="$1" message="$2" subject status=0
  refuse_bad_commit_message "$message" || return 1
  subject="$(commit_setting_subject "$CONFIG_FILE_NAME" "$message")"
  commit_config_path "$root" "$subject" || status=$?
  if [ "$status" -eq "$ORGANIZER_COMMIT_UNCHANGED" ] \
    && [ ! -e "$root/$CONFIG_FILE_NAME" ] && [ ! -L "$root/$CONFIG_FILE_NAME" ]; then
    commit_no_config_note "$CONFIG_FILE_NAME" >&2
    return 0
  fi
  say_unchanged "$status" "$CONFIG_FILE_NAME"
}

# Commit the briefs named, as commit_brief_paths does, and say so where
# nothing changed: an action that only commits was asked for a commit, and
# one that made none must not read as one that did.
commit_asked_briefs() {
  local plans="$1" root="$2" subject="$3" status=0 names
  shift 3
  names="$(format_record_names "$@")"
  commit_brief_paths "$plans" "$root" "$subject" "$@" || status=$?
  say_unchanged "$status" "$names"
}

# Hands back the status of a commit given, with nothing to commit said on
# stderr, naming the records given, and status 0.
say_unchanged() {
  [ "$1" -eq "$ORGANIZER_COMMIT_UNCHANGED" ] || return "$1"
  commit_unchanged_note "$2" >&2
}
