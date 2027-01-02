# shellcheck disable=SC2154 # The throwaway project's variables are set by the setup the suite loads.
bats_require_minimum_version 1.5.0

# Behavior tests for the organizer's actions that only commit: a built step, a
# rewritten brief, a save, a convention, a guidance entry and the config
# file. Each commits the records it names as they stand, writes no file, and
# refuses what it cannot vouch for with no commit.
#
# Each test runs the organizer's command on a throwaway project.

load project

setup() {
  setup_project
  conventions="$project/aidk-conventions"
  guidance="$project/aidk-guidance"
  config="$project/aidk-config.env"
  mkdir -p "$conventions" "$guidance"
  printf '# Names\n\n- A name says what it holds.\n' >"$conventions/names.md"
  printf '# Cards\n\n- A card opens with its title.\n' >"$guidance/cards.md"
  brief p2-required file-trash "Trash files." "[]" "[]" "[]"
  brief p2-required sharing "Share files." "[]" "[]" "[]"
  printf '\n## Steps\n\n1. **Bin.** Built 2026-10-01 (the bin).\n2. **Undo.** The undo.\n' >>"$plans/p2-required/file-trash.md"
  git -C "$project" add --all -- aidk-plans aidk-conventions aidk-guidance
  git -C "$project" commit --quiet -m "the records"
  trash="$plans/p2-required/file-trash.md"
  trash_path="aidk-plans/p2-required/file-trash.md"
}

committed_changes() {
  git -C "$project" diff-tree --no-commit-id --name-status -r HEAD
}

subject() {
  git -C "$project" log -1 --format=%s
}

head_commit() {
  git -C "$project" rev-parse HEAD
}

# Every file a session edits and an action of these could change, with its
# text.
records_state() {
  find "$plans" "$conventions" "$guidance" "$config" -type f -print -exec cat {} + 2>/dev/null || true
}

@test "built commits a brief whose step holds a built mark, leaving every file as it was" {
  printf 'Found while building.\n' >>"$trash"
  before="$(records_state)"

  run --separate-stderr organizer built file-trash 1
  [ "$status" -eq 0 ]
  [ -z "$output" ]
  actual="$(subject)"
  expected="$(commit_built_subject file-trash 1)"
  [ "$actual" = "$expected" ]
  changes="$(committed_changes)"
  [ "$changes" = $'M\t'"$trash_path" ]
  committed="$(git -C "$project" show "HEAD:$trash_path")"
  on_disk="$(cat "$trash")"
  [ "$committed" = "$on_disk" ]
  actual="$(records_state)"
  [ "$actual" = "$before" ]
}

@test "built refuses a step that holds no built mark, and a number that is no step of the brief, each with no commit" {
  printf 'Found while building.\n' >>"$trash"
  before="$(head_commit)"

  run --separate-stderr organizer built file-trash 2
  [ "$status" -eq 1 ]
  expected="$(refuse_step_unbuilt_note file-trash 2)"
  [ "$stderr" = "$expected" ]
  actual="$(head_commit)"
  [ "$actual" = "$before" ]

  run --separate-stderr organizer built file-trash 3
  [ "$status" -eq 1 ]
  expected="$(refuse_no_step_note file-trash 3)"
  [ "$stderr" = "$expected" ]
  actual="$(head_commit)"
  [ "$actual" = "$before" ]
}

@test "rewrite commits a brief changed and moved to another level, its old path removed, with both briefs whose after lists name it, in one commit" {
  brief p3-conditional search "Search." "[file-trash]" "[]" "[]"
  brief p4-optional tags "Tags." "[sharing, file-trash]" "[]" "[]"
  git -C "$project" add --all -- aidk-plans
  git -C "$project" commit --quiet -m "the waiters"
  before="$(head_commit)"
  mkdir -p "$plans/p1-critical"
  mv "$trash" "$plans/p1-critical/file-trash.md"
  printf 'Rewritten whole.\n' >>"$plans/p1-critical/file-trash.md"
  printf 'Waits for the rewrite.\n' >>"$plans/p3-conditional/search.md"
  printf 'Waits for the rewrite too.\n' >>"$plans/p4-optional/tags.md"
  printf 'Not named.\n' >>"$plans/p2-required/sharing.md"
  state="$(records_state)"

  run --separate-stderr organizer rewrite file-trash "Its steps now start with the undo"
  [ "$status" -eq 0 ]
  actual="$(git -C "$project" rev-parse HEAD^)"
  [ "$actual" = "$before" ]
  actual="$(subject)"
  expected="$(commit_rewrite_subject file-trash "Its steps now start with the undo")"
  [ "$actual" = "$expected" ]
  changes="$(committed_changes)"
  [ "$changes" = $'A\taidk-plans/p1-critical/file-trash.md\nD\t'"$trash_path"$'\nM\taidk-plans/p3-conditional/search.md\nM\taidk-plans/p4-optional/tags.md' ]
  actual="$(git -C "$project" show HEAD:aidk-plans/p1-critical/file-trash.md)"
  expected="$(cat "$plans/p1-critical/file-trash.md")"
  [ "$actual" = "$expected" ]
  actual="$(records_state)"
  [ "$actual" = "$state" ]
}

@test "save of two briefs, one changed, makes one commit that holds the one" {
  printf 'An answer written in.\n' >>"$trash"
  before="$(records_state)"

  run --separate-stderr organizer save "The operator's answers" file-trash sharing
  [ "$status" -eq 0 ]
  actual="$(subject)"
  expected="$(commit_save_subject "file-trash, sharing" "The operator's answers")"
  [ "$actual" = "$expected" ]
  changes="$(committed_changes)"
  [ "$changes" = $'M\t'"$trash_path" ]
  actual="$(records_state)"
  [ "$actual" = "$before" ]
}

@test "save of a brief with nothing changed makes no commit, and says so" {
  before="$(head_commit)"

  run --separate-stderr organizer save "Nothing new" sharing
  [ "$status" -eq 0 ]
  expected="$(commit_unchanged_note sharing)"
  [ "$stderr" = "$expected" ]
  actual="$(head_commit)"
  [ "$actual" = "$before" ]
}

@test "save of a name that stands nowhere and that git does not track is refused, with no commit" {
  printf 'An answer written in.\n' >>"$trash"
  before="$(head_commit)"

  run --separate-stderr organizer save "The answers" file-trash no-such-brief
  [ "$status" -eq 1 ]
  expected="$(refuse_no_kept_brief_note no-such-brief)"
  [ "$stderr" = "$expected" ]
  actual="$(head_commit)"
  [ "$actual" = "$before" ]
}

@test "save of a brief whose file is gone and whose removal is not committed commits the removal" {
  rm "$plans/p2-required/sharing.md"

  run --separate-stderr organizer save "Sharing was dropped" sharing
  [ "$status" -eq 0 ]
  changes="$(committed_changes)"
  [ "$changes" = $'D\taidk-plans/p2-required/sharing.md' ]
}

@test "a message that holds a line break is refused by each action that takes one, with no commit" {
  printf 'An answer written in.\n' >>"$trash"
  printf -- '- A second line.\n' >>"$conventions/names.md"
  printf '# The settings\n' >"$config"
  before="$(head_commit)"
  expected="$(refuse_commit_message_note)"

  run --separate-stderr organizer rewrite file-trash $'Two\nlines'
  [ "$status" -eq 1 ]
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer save $'Two\nlines' file-trash
  [ "$status" -eq 1 ]
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer convention $'Two\nlines' names
  [ "$status" -eq 1 ]
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer setting $'Two\nlines'
  [ "$status" -eq 1 ]
  [ "$stderr" = "$expected" ]
  actual="$(head_commit)"
  [ "$actual" = "$before" ]
}

@test "convention commits the conventions' file named, leaving every file as it was" {
  printf -- '- A name is one word where one will do.\n' >>"$conventions/names.md"
  printf 'An answer not named.\n' >>"$trash"
  before="$(records_state)"

  run --separate-stderr organizer convention "Names are short" names
  [ "$status" -eq 0 ]
  actual="$(subject)"
  expected="$(commit_collection_subject names convention "Names are short")"
  [ "$actual" = "$expected" ]
  changes="$(committed_changes)"
  [ "$changes" = $'M\taidk-conventions/names.md' ]
  committed="$(git -C "$project" show HEAD:aidk-conventions/names.md)"
  on_disk="$(cat "$conventions/names.md")"
  [ "$committed" = "$on_disk" ]
  actual="$(records_state)"
  [ "$actual" = "$before" ]
}

@test "convention refuses a name that is no file of the conventions folder, with no commit" {
  printf -- '- A second line.\n' >>"$conventions/names.md"
  before="$(head_commit)"

  run --separate-stderr organizer convention "Names" names no-such-entry
  [ "$status" -eq 1 ]
  expected="\"no-such-entry\" is no file of the conventions folder $conventions, so nothing was committed."
  [ "$stderr" = "$expected" ]
  actual="$(head_commit)"
  [ "$actual" = "$before" ]
}

@test "convention commits an entry renamed, its file removed and the new one written, in one commit" {
  rm "$conventions/names.md"
  printf '# Naming\n\n- A name says what it holds.\n' >"$conventions/naming.md"

  run --separate-stderr organizer convention "Names renamed" names naming
  [ "$status" -eq 0 ]
  changes="$(committed_changes)"
  [ "$changes" = $'D\taidk-conventions/names.md\nA\taidk-conventions/naming.md' ]
}

@test "convention refuses a name that leaves the folder by .. or by a link, with no commit" {
  printf 'An answer written in.\n' >>"$trash"
  printf 'Outside the folder.\n' >"$project/outside.md"
  ln -s ../outside.md "$conventions/linked.md"
  mkdir "$conventions/drafts"
  before="$(head_commit)"

  run --separate-stderr organizer convention "Leaves" ../aidk-plans/p2-required/file-trash
  [ "$status" -eq 1 ]
  expected="$(refuse_no_entry_note ../aidk-plans/p2-required/file-trash conventions "$conventions")"
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer convention "Leaves" drafts/../../aidk-plans/p2-required/file-trash
  [ "$status" -eq 1 ]
  expected="$(refuse_no_entry_note drafts/../../aidk-plans/p2-required/file-trash conventions "$conventions")"
  [ "$stderr" = "$expected" ]
  run --separate-stderr organizer convention "Leaves" linked
  [ "$status" -eq 1 ]
  expected="$(refuse_no_entry_note linked conventions "$conventions")"
  [ "$stderr" = "$expected" ]
  actual="$(head_commit)"
  [ "$actual" = "$before" ]
}

@test "guidance commits the guidance file named, leaving every file as it was" {
  printf -- '- A card holds one subject.\n' >>"$guidance/cards.md"
  printf -- '- A convention line not named.\n' >>"$conventions/names.md"
  before="$(records_state)"

  run --separate-stderr organizer guidance "Cards hold one subject" cards
  [ "$status" -eq 0 ]
  actual="$(subject)"
  expected="$(commit_collection_subject cards guidance "Cards hold one subject")"
  [ "$actual" = "$expected" ]
  changes="$(committed_changes)"
  [ "$changes" = $'M\taidk-guidance/cards.md' ]
  committed="$(git -C "$project" show HEAD:aidk-guidance/cards.md)"
  on_disk="$(cat "$guidance/cards.md")"
  [ "$committed" = "$on_disk" ]
  actual="$(records_state)"
  [ "$actual" = "$before" ]
}

@test "guidance refuses a name that is a file of the conventions folder and not of the guidance folder, with no commit" {
  printf -- '- A second line.\n' >>"$conventions/names.md"
  before="$(head_commit)"

  run --separate-stderr organizer guidance "Names" names
  [ "$status" -eq 1 ]
  expected="$(refuse_no_entry_note names guidance "$guidance")"
  [ "$stderr" = "$expected" ]
  actual="$(head_commit)"
  [ "$actual" = "$before" ]
}

@test "setting commits the config file, leaving every file as it was" {
  printf '# The kit'\''s settings.\nAIDK_PLANS=aidk-plans\n' >"$config"
  before="$(records_state)"

  run --separate-stderr organizer setting "The briefs folder named"
  [ "$status" -eq 0 ]
  actual="$(subject)"
  expected="$(commit_setting_subject aidk-config.env "The briefs folder named")"
  [ "$actual" = "$expected" ]
  changes="$(committed_changes)"
  [ "$changes" = $'A\taidk-config.env' ]
  actual="$(records_state)"
  [ "$actual" = "$before" ]
}

@test "setting with no config file makes no commit, and says so" {
  before="$(head_commit)"

  run --separate-stderr organizer setting "Nothing to set"
  [ "$status" -eq 0 ]
  expected="$(commit_no_config_note aidk-config.env)"
  [ "$stderr" = "$expected" ]
  actual="$(head_commit)"
  [ "$actual" = "$before" ]
}
