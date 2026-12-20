# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
# shellcheck disable=SC1010 # done is the organizer's subcommand here, never a loop's end.
bats_require_minimum_version 1.5.0

# Behavior tests for what the organizer's writing actions commit: each file of
# the briefs folder that carries the name of a brief the action names, whole
# as it stands, and nothing else; a briefs folder git ignores, and git's own
# lock held by another, each said; and nothing ever pushed.
#
# Each test runs the organizer's command on a throwaway project with an
# origin, and ends by reading the origin back as it was.

load project

setup() {
  setup_project
  brief p2-required file-trash "Trash files." "[]" "[]" "[]"
  brief p2-required sharing "Share files." "[]" "[]" "[]"
  commit_plans "the briefs"
  add_origin
  trash="$plans/p2-required/file-trash.md"
  trash_path="aidk-plans/p2-required/file-trash.md"
}

# The paths the commit at HEAD changed, one per line, with git's letter for
# each change.
committed_changes() {
  git -C "$project" diff-tree --no-commit-id --name-status -r HEAD
}

subject() {
  git -C "$project" log -1 --format=%s "${1:-HEAD}"
}

@test "a wait writes the after line and makes one commit that holds the brief alone, while another path stays staged" {
  printf 'Staged by another session.\n' >>"$plans/p2-required/sharing.md"
  git -C "$project" add aidk-plans/p2-required/sharing.md
  before="$(git -C "$project" rev-parse HEAD)"

  run --separate-stderr organizer wait file-trash sharing
  [ "$status" -eq 0 ]
  [ "$output" = "$trash" ]
  parent="$(git -C "$project" rev-parse HEAD^)"
  changes="$(committed_changes)"
  committed="$(git -C "$project" show "HEAD:$trash_path")"
  on_disk="$(cat "$trash")"
  staged="$(git -C "$project" diff --cached --name-only)"
  [ "$parent" = "$before" ]
  actual="$(subject)"
  expected="$(commit_wait_subject file-trash sharing)"
  [ "$actual" = "$expected" ]
  [ "$changes" = $'M\t'"$trash_path" ]
  [[ "$on_disk" == *$'\nafter: [sharing]\n'* ]]
  [ "$committed" = "$on_disk" ]
  [ "$staged" = "aidk-plans/p2-required/sharing.md" ]
  actual="$(origin_refs)"
  [ "$actual" = "$origin_before" ]
}

@test "a wait on a brief that holds another hand's edit, not yet committed, commits the whole file" {
  printf 'A finding of another session.\n' >>"$trash"

  run --separate-stderr organizer wait file-trash sharing
  [ "$status" -eq 0 ]
  committed="$(git -C "$project" show "HEAD:$trash_path")"
  [[ "$committed" == *$'\nafter: [sharing]\n'* ]]
  [[ "$committed" == *"A finding of another session."* ]]
  on_disk="$(cat "$trash")"
  [ "$committed" = "$on_disk" ]
  actual="$(origin_refs)"
  [ "$actual" = "$origin_before" ]
}

@test "a draft is written and committed as a new file" {
  hand_in $'Something broke.\n# Something broke today\n\nThe item.'
  run --separate-stderr organizer draft p4-optional new-item session-1 "$input"
  [ "$status" -eq 0 ]
  [ "$output" = "$plans/p4-optional/new-item.md" ]
  changes="$(committed_changes)"
  committed="$(git -C "$project" show HEAD:aidk-plans/p4-optional/new-item.md)"
  actual="$(subject)"
  expected="$(commit_draft_subject new-item)"
  [ "$actual" = "$expected" ]
  [ "$changes" = $'A\taidk-plans/p4-optional/new-item.md' ]
  on_disk="$(cat "$plans/p4-optional/new-item.md")"
  [ "$committed" = "$on_disk" ]
  actual="$(origin_refs)"
  [ "$actual" = "$origin_before" ]
}

@test "a take of a brief with an edit not yet committed makes the mark and commits the brief" {
  printf 'An answer written in.\n' >>"$trash"

  run --separate-stderr organizer take file-trash session-1
  [ "$status" -eq 0 ]
  [ -f "$marks/file-trash" ]
  changes="$(committed_changes)"
  committed="$(git -C "$project" show "HEAD:$trash_path")"
  actual="$(subject)"
  expected="$(commit_take_subject file-trash)"
  [ "$actual" = "$expected" ]
  [ "$changes" = $'M\t'"$trash_path" ]
  on_disk="$(cat "$trash")"
  [ "$committed" = "$on_disk" ]
  actual="$(origin_refs)"
  [ "$actual" = "$origin_before" ]
}

@test "a take of a brief with no edit makes the mark and no commit" {
  before="$(git -C "$project" rev-parse HEAD)"

  run --separate-stderr organizer take file-trash session-1
  [ "$status" -eq 0 ]
  [ -f "$marks/file-trash" ]
  actual="$(git -C "$project" rev-parse HEAD)"
  [ "$actual" = "$before" ]
  actual="$(origin_refs)"
  [ "$actual" = "$origin_before" ]
}

@test "a done of a brief with an edit not yet committed, and two briefs waiting on it, commits its last text, then its removal with both waiters" {
  brief p3-conditional search "Search." "[file-trash]" "[]" "[]"
  brief p4-optional tags "Tags." "[sharing, file-trash]" "[]" "[]"
  commit_plans "the waiters"
  before="$(git -C "$project" rev-parse HEAD)"
  printf 'The last finding.\n' >>"$trash"
  last="$(cat "$trash")"

  run --separate-stderr organizer done file-trash
  [ "$status" -eq 0 ]
  first="$(git -C "$project" rev-parse HEAD~1)"
  parent="$(git -C "$project" rev-parse HEAD~2)"
  first_changes="$(git -C "$project" diff-tree --no-commit-id --name-status -r HEAD~1)"
  first_text="$(git -C "$project" show "HEAD~1:$trash_path")"
  changes="$(committed_changes)"
  [ "$parent" = "$before" ]
  actual="$(subject "$first")"
  expected="$(commit_done_text_subject file-trash)"
  [ "$actual" = "$expected" ]
  [ "$first_changes" = $'M\t'"$trash_path" ]
  [ "$first_text" = "$last" ]
  actual="$(subject)"
  expected="$(commit_done_subject file-trash)"
  [ "$actual" = "$expected" ]
  [ "$changes" = $'D\t'"$trash_path"$'\nM\taidk-plans/p3-conditional/search.md\nM\taidk-plans/p4-optional/tags.md' ]
  actual="$(git -C "$project" show HEAD:aidk-plans/p4-optional/tags.md)"
  expected="$(cat "$plans/p4-optional/tags.md")"
  [ "$actual" = "$expected" ]
  actual="$(git -C "$project" show HEAD:aidk-plans/p3-conditional/search.md)"
  expected="$(cat "$plans/p3-conditional/search.md")"
  [ "$actual" = "$expected" ]
  actual="$(origin_refs)"
  [ "$actual" = "$origin_before" ]
}

@test "a wait on a briefs folder that git ignores is written, not committed, said so, and ends 0" {
  printf 'aidk-plans/\n' >>"$project/.git/info/exclude"
  git -C "$project" rm --quiet -r --cached aidk-plans
  git -C "$project" commit --quiet -m "the briefs untracked"
  before="$(git -C "$project" rev-parse HEAD)"

  run --separate-stderr organizer wait file-trash sharing
  [ "$status" -eq 0 ]
  on_disk="$(cat "$trash")"
  [[ "$on_disk" == *$'\nafter: [sharing]\n'* ]]
  actual="$(git -C "$project" rev-parse HEAD)"
  [ "$actual" = "$before" ]
  expected="$(commit_ignored_note file-trash)"
  [ "$stderr" = "$expected" ]
  actual="$(origin_refs)"
  [ "$actual" = "$origin_before" ]
}

@test "a wait while another process holds git's own lock leaves the after line on disk, commits nothing, says so, and ends not 0" {
  before="$(git -C "$project" rev-parse HEAD)"
  touch "$project/.git/index.lock"

  run --separate-stderr organizer wait file-trash sharing
  rm "$project/.git/index.lock"
  [ "$status" -ne 0 ]
  on_disk="$(cat "$trash")"
  [[ "$on_disk" == *$'\nafter: [sharing]\n'* ]]
  actual="$(git -C "$project" rev-parse HEAD)"
  [ "$actual" = "$before" ]
  expected="$(commit_git_locked_note file-trash)"
  [ "$stderr" = "$expected" ]
  actual="$(origin_refs)"
  [ "$actual" = "$origin_before" ]
}
