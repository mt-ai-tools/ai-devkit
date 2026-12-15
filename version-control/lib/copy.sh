# shellcheck shell=bash
# A copy of the project: a clone of its own, in a folder of its own, holding
# what the origins hold. Expects the words, origin, repository, committed
# modules, copy steps, copy pushes, copy fetches, copy left out, copy
# repository and copy sub-repositories libraries sourced, and the kit's git
# variables reader.
#
# A copy is cloned from the repositories on the disk, so a first make
# downloads only what the disk lacks; then every repository is pointed at its
# real origin and fetched, so the copy holds what is pushed, never the disk's
# own commits. It reads the source's objects and refs and never writes to the
# source, and an untracked file there, a filled-in config holding local
# secrets among them, is never in what a clone takes. A git worktree was passed
# over: it writes into the source repository's own records, and
# sub-repositories sit badly in worktrees.

# Brings the copy to the pushed state, making it where no repository of its
# own stands at its folder: the project on its origin's default branch, each
# sub-repository at its pin or on its origin's default branch as the standing
# says, nothing else in the working trees but what the patterns kept match,
# and pushes refused in every repository. Whatever the copy held before is
# gone, so the caller hands only a folder that is its copy.
#
# Takes the source project, the copy's folder, the log, the standing, the name
# of an array of paths left out of the project, and the name of an array of
# patterns a clear keeps. The folder, where it stands but holds no repository
# of its own, must be empty. Every step's output goes to the end of the log.
#
# Status 1 where a step fails, with that step's words, which never carry a
# url, on stdout; the copy is then left as the step left it, for the caller to
# remove or make again.
#
# Runs in a subshell of its own, so a failure ends only the make, and the git
# variables it clears stay set in the caller's shell.
refresh_copy() (
  local source="$1" copy="$2" log="$3" standing="$4" what url cloned=0
  local -n copy_left_out="$5" copy_kept="$6"
  clear_inherited_git_variables || fail_copy "$log" copy_git_variables_unreadable_note
  is_copy_standing "$standing" || fail_copy "$log" copy_unknown_standing_note "$standing"
  what="$(copy_project_subject_log)"
  url="$(get_origin_url "$source")" || fail_copy "$log" copy_source_origin_not_one_url_note
  if ! is_own_repository "$copy"; then
    if [ -e "$copy" ]; then
      rmdir -- "$copy" 2>/dev/null || fail_copy "$log" copy_folder_taken_note "$copy"
    fi
    run_copy_step "$log" copy_clone_from_disk_step_log "$what" -- git clone --quiet --no-checkout -- "$source" "$copy"
    cloned=1
  fi
  point_copy_at_origin "$log" "$copy" "$url" "$what"
  run_copy_step "$log" copy_fetch_step_log "$what" -- fetch_origin "$copy"
  leave_out_paths "$log" "$copy" "$what" "${copy_left_out[@]}"
  if [ "$cloned" -eq 1 ]; then
    run_copy_step "$log" copy_drop_branches_step_log "$what" -- drop_local_branches "$copy"
  fi
  check_out_default_branch "$log" "$copy" "$what"
  clear_working_tree "$log" "$copy" "$what" "${copy_kept[@]}"
  refresh_sub_repositories "$log" "$copy" "$source" "" "$standing" "${copy_kept[@]}"
)
