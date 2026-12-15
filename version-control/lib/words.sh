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

# Takes the command, the reason and the log its output is kept in.
version_control_failed_note() {
  printf '%s: failed: %s; its output is kept in %s\n' "$1" "$2" "$3"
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

# --- A new copy's make, with its after-copy command and its record.

copy_after_copy_step_log() {
  printf '%s: run the after-copy command\n' "$1"
}

copy_after_copy_not_absolute_note() {
  printf 'the after-copy command is not an absolute path\n'
}

# Takes the log's ending and the record's ending. The name is not said back:
# a name refused may hold a line break.
copy_name_bad_note() {
  printf 'a copy is named for its holder: letters, digits and . _ @ : - only, starting with a letter or digit, and never ending in %s or %s\n' "$1" "$2"
}

# Takes the copy's folder.
copy_folder_stands_note() {
  printf '%s stands already\n' "$1"
}

copy_log_unmade_note() {
  printf 'the log beside %s cannot be written\n' "$1"
}

copy_changes_unreadable_note() {
  printf 'what the make left changed cannot be read\n'
}

copy_record_unwritten_note() {
  printf 'the record beside the copy cannot be written\n'
}

# --- A copy's unsaved work, as a removal or a refresh would lose it. Each
# kind names what holds it: files by their paths from the copy's root,
# commits and stashes by their repositories.

# Takes the paths, joined.
unsaved_not_committed_note() {
  printf 'not committed: %s\n' "$1"
}

# Takes the repositories, joined.
unsaved_not_pushed_note() {
  printf 'not pushed: commits in %s\n' "$1"
}

unsaved_other_branches_note() {
  printf 'on other branches: commits not pushed in %s\n' "$1"
}

unsaved_stashed_note() {
  printf 'stashed: changes in %s\n' "$1"
}

unsaved_process_inside_note() {
  printf 'a process works inside it\n'
}

unsaved_unreadable_note() {
  printf 'what it holds cannot be read\n'
}

unsaved_processes_unreadable_note() {
  printf 'whether a process works inside it cannot be read\n'
}

# What joins two names in a list, and two kinds of work.
unsaved_name_joiner_note() {
  printf ', '
}

unsaved_kind_joiner_note() {
  printf '; '
}

# --- A copy's removal.

# Takes the path given. Said for every refusal alike: a path may come from an
# event that someone else wrote.
remove_not_a_copy_note() {
  printf '%s is not a copy of this project in the folder given\n' "$1"
}

remove_unknown_how_note() {
  printf 'a removal takes "%s" or "%s"\n' "$1" "$2"
}

# Takes the copy and what it holds.
remove_kept_note() {
  printf '%s is kept: %s\n' "$1" "$2"
}

# Takes the copy. Said where nothing was removed.
remove_not_set_aside_note() {
  printf '%s could not be set aside for deletion\n' "$1"
}

# Takes the copy and the folder its leftovers lie in.
remove_cut_short_note() {
  printf '%s was set aside, but its deletion was cut short: what is left lies in %s\n' "$1" "$2"
}

# --- The clean copies' command.

# The name its refusals and failures carry.
# shellcheck disable=SC2034 # Read by the command that hands out clean copies.
CLEAN_COPY_NAME=clean-copy

clean_copy_usage_note() {
  printf 'takes one of: take <holder>, free <copy> <holder>, list\n'
}

# Takes the pool.
clean_copy_pool_unmade_note() {
  printf 'no folder for clean copies can be made in %s\n' "$1"
}

# Takes the holder and the folder of clean copies.
clean_copy_take_running_note() {
  printf 'a take for %s runs already, or its hold cannot be made in %s\n' "$1" "$2"
}

# Takes the copy.
clean_copy_stands_note() {
  printf '%s stands already; free it before a take\n' "$1"
}

# Said for every refusal of a copy alike. The copy given is not said back: it
# may hold a line break.
clean_copy_not_a_copy_note() {
  printf 'the copy given is not one of this project'\''s clean copies\n'
}

# Takes the copy, its holder and who asked.
clean_copy_held_by_other_note() {
  printf '%s is held by %s, not by %s\n' "$1" "$2" "$3"
}

# --- The list's lines, one for each clean copy. Each takes the copy, and the
# holder where the record names one.

clean_copy_running_line_output() {
  printf '%s: held by %s, whose program runs\n' "$1" "$2"
}

clean_copy_ended_line_output() {
  printf '%s: held by %s, whose program has ended, so the next take removes it\n' "$1" "$2"
}

clean_copy_unnamed_line_output() {
  printf '%s: held by %s, who named no program, so only a free removes it\n' "$1" "$2"
}

clean_copy_unrecorded_line_output() {
  printf '%s: its record is missing or cannot be read: a take may be making it\n' "$1"
}
