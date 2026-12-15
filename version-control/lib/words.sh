# shellcheck shell=bash
# Every word version control hands its reader, in one place, so the suite
# asserts the wiring rather than the wording. Sourced, never executed.

# The name the push's lines carry. A project's own command that wraps the
# push carries the same name, so its refusals and the push's read as one.
VERSION_CONTROL_PUSH_NAME=push-main

# --- Frames around why a command stopped. Each names the command.

version_control_refused_note() {
  printf '%s: refused: %s\n' "$1" "$2"
}

# --- The push. No line carries a url: a url may hold a credential.

# Said on stdout before the push runs, so a push run from the wrong place
# shows which folder it pushed.
push_folder_note() {
  printf '%s: pushing %s to its origin'\''s %s\n' "$VERSION_CONTROL_PUSH_NAME" "$1" "$2"
}

push_usage_note() {
  printf 'takes exactly one repository path: . for the project, or the path of a sub-repository\n'
}

push_project_not_found_note() {
  printf 'the kit lies in no project: it is neither a sub-repository of one nor a folder inside one\n'
}

push_git_variables_unreadable_note() {
  printf 'which inherited git variables to clear cannot be read\n'
}

push_path_option_shaped_note() {
  printf 'a path never starts with -\n'
}

push_path_not_sub_repository_note() {
  printf 'the path is not a sub-repository the project'\''s committed .gitmodules names\n'
}

push_relative_url_unresolved_note() {
  printf 'the relative url the committed .gitmodules records for the path cannot be resolved against the project'\''s one origin url\n'
}

push_not_own_repository_note() {
  printf 'no repository of its own stands at the path\n'
}

push_origin_not_one_url_note() {
  printf 'the repository'\''s origin is not exactly one url\n'
}

push_push_url_unreadable_note() {
  printf 'where a push to the repository'\''s origin would go cannot be read\n'
}

push_push_url_not_origin_note() {
  printf 'git'\''s push url for the repository'\''s origin is not exactly its one origin url\n'
}

push_fetch_url_unreadable_note() {
  printf 'where a read of the repository'\''s origin would go cannot be read\n'
}

push_fetch_url_not_origin_note() {
  printf 'git'\''s fetch url for the repository'\''s origin is not exactly its one origin url\n'
}

push_not_on_branch_note() {
  printf 'the repository is not on a branch\n'
}

push_default_branch_unreadable_note() {
  printf 'the origin'\''s default branch cannot be read\n'
}

push_not_on_default_branch_note() {
  printf 'the repository is not on its origin'\''s default branch\n'
}

push_commit_not_on_branch_note() {
  printf 'the commit given is not on the repository'\''s default branch\n'
}

# --- A copy's make and refresh. Each step is written to the copy's log as it
# starts, and named where it fails. Most name what they work on first: the
# project, or one sub-repository. A step's words carry _log, as every run
# writes them; a word that only a failure says stays _note. No word carries a
# url.

copy_step_heading_log() {
  printf '== %s\n' "$1"
}

copy_failed_log() {
  printf 'failed: %s\n' "$1"
}

copy_project_subject_log() {
  printf 'the project\n'
}

# Takes the sub-repository's path from the copy's root.
copy_sub_repository_subject_log() {
  printf 'sub-repository %s\n' "$1"
}

copy_clone_from_disk_step_log() {
  printf '%s: clone from the disk\n' "$1"
}

copy_clone_from_origin_step_log() {
  printf '%s: clone from its origin\n' "$1"
}

copy_point_origin_step_log() {
  printf '%s: point the origin at the real one\n' "$1"
}

copy_refuse_pushes_step_log() {
  printf '%s: refuse pushes\n' "$1"
}

copy_fetch_step_log() {
  printf '%s: fetch, and note its origin'\''s default branch\n' "$1"
}

copy_leave_out_step_log() {
  printf '%s: leave out the paths given\n' "$1"
}

copy_drop_branches_step_log() {
  printf '%s: drop the disk'\''s branches\n' "$1"
}

copy_check_out_branch_step_log() {
  printf '%s: check out its origin'\''s default branch\n' "$1"
}

copy_check_out_pin_step_log() {
  printf '%s: check out its pin\n' "$1"
}

copy_clear_step_log() {
  printf '%s: clear untracked files\n' "$1"
}

copy_register_step_log() {
  printf '%s: read its sub-repositories'\'' urls as git reads them\n' "$1"
}

# Takes the log, beside which the folder is made.
copy_fetch_files_note() {
  printf 'no folder for the fetches'\'' output can be made beside %s\n' "$1"
}

copy_git_variables_unreadable_note() {
  printf 'which inherited git variables to clear cannot be read\n'
}

copy_unknown_standing_note() {
  printf 'sub-repositories cannot stand "%s"\n' "$1"
}

copy_left_out_path_bad_note() {
  printf 'a path left out is empty, starts with / or -, holds a line break, or climbs with ..\n'
}

copy_source_origin_not_one_url_note() {
  printf 'the project'\''s origin is not exactly one url\n'
}

# Takes the copy's folder.
copy_folder_taken_note() {
  printf '%s holds something that is not a repository of its own\n' "$1"
}

# Takes the repository's subject.
copy_read_gitmodules_note() {
  printf '%s: its committed .gitmodules cannot be read\n' "$1"
}

copy_sub_repository_no_url_note() {
  printf '%s: the committed .gitmodules records no url\n' "$1"
}

copy_sub_repository_not_pinned_note() {
  printf '%s: the committed .gitmodules names it, but nothing is pinned there\n' "$1"
}

copy_no_default_branch_note() {
  printf '%s: its origin names no default branch\n' "$1"
}

copy_pin_not_on_origin_note() {
  printf '%s: its pinned commit is on no branch its origin holds\n' "$1"
}
