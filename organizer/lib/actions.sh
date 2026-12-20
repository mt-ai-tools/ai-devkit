#!/usr/bin/env bash
# The organizer's actions that write a brief, a draft or a mark: each run under
# the organizer's one lock, from before it reads a brief to after its commit.
# Each wires the concern that writes to the commit that follows it. Sourced,
# never executed.
#
# Each runs under the errexit of the organizer's command, as the writes ran
# before the lock: a write that fails ends the action there, before its
# commit, with the write's own status.
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/runners/lock.sh"
. "$(dirname "${BASH_SOURCE[0]}")/../../lib/readers/project-locks.sh"
. "$(dirname "${BASH_SOURCE[0]}")/clock.sh"
. "$(dirname "${BASH_SOURCE[0]}")/briefs.sh"
. "$(dirname "${BASH_SOURCE[0]}")/marks.sh"
. "$(dirname "${BASH_SOURCE[0]}")/draft.sh"
. "$(dirname "${BASH_SOURCE[0]}")/done.sh"
. "$(dirname "${BASH_SOURCE[0]}")/kept.sh"
. "$(dirname "${BASH_SOURCE[0]}")/wait.sh"
. "$(dirname "${BASH_SOURCE[0]}")/commits.sh"
. "$(dirname "${BASH_SOURCE[0]}")/words.sh"

# The one lock every action takes, whichever brief it names: each ends in a
# commit, and git lets one writer at a time change a repository's index, so a
# lock for each brief would still need one for the repository.
ORGANIZER_LOCK_NAME="organizer"

# --- Runs.

# Runs the action given, with its arguments, under the organizer's lock in the
# project's locks folder, and hands back its status. Refused, the action not
# run, with the runner's reason and the organizer's words on stderr and
# status 1, where the lock cannot be taken in time or at all.
#
# Called as a plain command, never in a condition: bash ignores errexit in
# everything a condition runs, so the action would run on past a failed
# write. The subshell turns errexit on again for the action alone, so its
# status can be read here rather than ending the command.
run_organizer_action() {
  local locks status=0
  if ! locks="$(find_project_locks)"; then
    refuse_action_unlocked_note >&2
    return 1
  fi
  set +e
  (
    set -e
    run_under_lock "$locks" "$ORGANIZER_LOCK_NAME" "$@"
  )
  status=$?
  set -e
  [ "$status" -ne "$LOCK_REFUSED" ] || { refuse_action_unlocked_note >&2; return 1; }
  return "$status"
}

# --- Writes.

# Take a brief or a draft for a session, then commit the brief where it holds
# changes.
take_action() {
  local plans="$1" root="$2" marks="$3" brief="$4" session="$5" now subject
  refuse_unknown_brief "$plans" "$brief" || return 1
  refuse_waiting_brief "$plans" "$brief" || return 1
  now="$(get_now)"
  take_brief "$marks" "$brief" "$session" "$now"
  subject="$(commit_take_subject "$brief")"
  commit_brief_names "$plans" "$root" "$subject" "$brief"
}

# Write a brief's wait on another, then commit the brief.
wait_action() {
  local plans="$1" root="$2" brief="$3" on="$4" subject
  write_wait "$plans" "$brief" "$on"
  subject="$(commit_wait_subject "$brief" "$on")"
  commit_brief_names "$plans" "$root" "$subject" "$brief"
}

# Write a new draft, from what the file named hands in, then commit it.
draft_action() {
  local plans="$1" root="$2" level="$3" name="$4" session="$5" handed="$6" subject
  write_draft "$plans" "$level" "$name" "$session" "$handed"
  subject="$(commit_draft_subject "$name")"
  commit_brief_names "$plans" "$root" "$subject" "$name"
}

# Finish a brief, in two commits: first its last text, where it holds changes,
# so its removal never loses that text from history; then its removal with
# every waiter it rewrote. Where the first commit fails, the brief is not
# finished. The session that held it lets its kept copies go, where this was
# its last brief.
done_action() {
  local plans="$1" root="$2" marks="$3" kept="$4" brief="$5" subject changed path name values holder
  local -a names=("$brief")
  refuse_unknown_brief "$plans" "$brief" || return 1
  holder=""
  if [ -f "$marks/$brief" ]; then
    values="$(read_mark "$marks/$brief")"
    IFS="$HEADER_US" read -r holder _ <<<"$values"
  fi
  subject="$(commit_done_text_subject "$brief")"
  if ! commit_brief_names "$plans" "$root" "$subject" "$brief"; then
    refuse_done_uncommitted_note "$brief" >&2
    return 1
  fi
  changed="$(finish_brief "$plans" "$marks" "$brief")"
  printf '%s\n' "$changed"
  # Copies left behind do not undo a finish: the notice never reads them once
  # the session holds no brief. A holder that cannot be read has no copies to
  # name.
  if is_session_id "$holder"; then
    free_unheld_session_copies "$marks" "$kept" "$holder" || true
  fi
  while IFS= read -r path; do
    name="$(basename "$path" .md)"
    [ "$name" = "$brief" ] || names+=("$name")
  done <<<"$changed"
  subject="$(commit_done_subject "$brief")"
  commit_brief_names "$plans" "$root" "$subject" "${names[@]}"
}
