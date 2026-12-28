# shellcheck shell=bash
# The fetches of a copy's repositories. Expects the words and the copy steps
# libraries sourced.

# Sub-repositories fetched at once, most often all from one host serving
# every origin: enough to overlap their waits on it, and under the ten
# connections at once past which an SSH server on its defaults starts dropping
# new ones, which would fail the make.
COPY_FETCHES_AT_ONCE=8

# Fetches the repository's origin, and notes the branch the origin names as
# its default. The note is asked of the origin itself, and serves only a
# reading of the copy: the push asks the origin again. Never into the
# sub-repositories: git would fetch, on its own terms, those whose pin moved,
# while each one's fetch is decided by the make, in one place. Tags the origin
# lacks go too, so a tag cloned from the disk keeps no local commit in the
# copy.
fetch_origin() {
  git -C "$1" fetch --quiet --prune --prune-tags --no-recurse-submodules origin &&
    git -C "$1" remote set-head origin --auto
}

# Fetches every sub-repository at a path under the repository, side by side,
# at most COPY_FETCHES_AT_ONCE at a time. Takes the log, the repository, the
# prefix its paths take from the copy's root, then the paths.
#
# Each fetch is mostly a wait on the origin's host, and one after another they
# were most of a make's time (about 130 of 158 seconds over 86 sub-repositories,
# measured 2026-10-26). Background jobs and wait, rather than git fetch
# --multiple or --jobs, which fetch several remotes or sub-repositories of one
# repository and never separate repositories; and rather than xargs -P, which
# runs a command per sub-repository and could not call the functions here
# without a shell of its own for each. Each fetch writes to a file of its own,
# and the files join the log in path order once all are done, so the log reads
# as one fetch after another rather than lines of several interleaved. A failed
# fetch fails the make only once every fetch has ended, so no fetch is left
# running into the next make of the copy.
fetch_sub_repositories() {
  local log="$1" repo="$2" prefix="$3" parts path what label i=0 running=0 failed=""
  shift 3
  # The files' folder lies beside the copies and begins with a dot, which no
  # copy's name may. Named any other way, a sweep that another take runs
  # meanwhile reads it as a copy that a make cut short, and removes it while
  # the fetches still write into it.
  parts="$(mktemp -d -- "$(dirname -- "$log")/.$(basename -- "$log").fetches.XXXXXX")" ||
    fail_copy "$log" copy_fetch_files_note "$log"
  for path in "$@"; do
    fetch_into "$repo/$path" "$parts/$i" &
    running=$((running + 1))
    if [ "$running" -ge "$COPY_FETCHES_AT_ONCE" ]; then
      # Each fetch's own status is read from its file below, so the one wait
      # returns says nothing needed here.
      wait -n || true
      running=$((running - 1))
    fi
    i=$((i + 1))
  done
  wait
  i=0
  for path in "$@"; do
    what="$(copy_sub_repository_subject_log "$prefix$path")"
    label="$(copy_fetch_step_log "$what")"
    copy_step_heading_log "$label" >>"$log"
    cat -- "$parts/$i.out" >>"$log" 2>/dev/null || true
    if [ -z "$failed" ] && ! fetch_succeeded "$parts/$i"; then
      failed="$what"
    fi
    i=$((i + 1))
  done
  rm -rf -- "$parts"
  [ -z "$failed" ] || fail_copy "$log" copy_fetch_step_log "$failed"
}

# One fetch, its output and its status each in a file named from the part.
fetch_into() {
  local repo="$1" part="$2" status=0
  fetch_origin "$repo" >"$part.out" 2>&1 || status=$?
  printf '%s\n' "$status" >"$part.status"
}

# Whether the fetch written to the part ended well; a part with no status, a
# fetch killed before it wrote one, did not.
fetch_succeeded() {
  local status
  { read -r status <"$1.status"; } 2>/dev/null || return 1
  [ "$status" = 0 ]
}
