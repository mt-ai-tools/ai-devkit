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
