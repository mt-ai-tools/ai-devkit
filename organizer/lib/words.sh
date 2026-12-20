#!/usr/bin/env bash
# Every word the organizer hands the operator — problems, refusals, the list's
# headings and ages — in one place, so the suite asserts the wiring rather than
# the wording. Sourced, never executed.

# --- Problems the check finds. Each names the brief first, so a list of them
# reads as which brief to open and what to fix in it.

problem_bad_name_note() {
  printf '%s: the file name is not a brief name (lower-case letters, digits and hyphens).\n' "$1"
}

problem_in_no_level_note() {
  printf '%s: in no level; it lies directly in the briefs folder, and belongs in one of its level folders.\n' "$1"
}

problem_name_in_levels_note() {
  printf '%s: found in more than one level (%s); keep it in one.\n' "$1" "$2"
}

problem_unknown_level_folder_note() {
  printf 'folder %s: not a level, so nothing in it is read; the levels are %s.\n' "$1" "$2"
}

problem_bad_draft_value_note() {
  printf '%s: draft holds "%s"; a draft says true, and a brief has no draft line.\n' "$1" "$2"
}

problem_missing_field_note() {
  printf '%s: the header has no %s.\n' "$1" "$2"
}

problem_folded_summary_note() {
  printf '%s: the summary is not written on its own line.\n' "$1"
}

problem_bad_writer_note() {
  printf '%s: written-by holds "%s", which is not a session id (letters, digits and hyphens).\n' "$1" "$2"
}

problem_not_a_list_note() {
  printf '%s: %s is not a list in [...] form.\n' "$1" "$2"
}

problem_bad_after_name_note() {
  printf '%s: after holds "%s", which is not a brief name.\n' "$1" "$2"
}

problem_after_missing_note() {
  printf '%s: after names %s, which is no brief in the folder.\n' "$1" "$2"
}

problem_cycle_note() {
  printf '%s: its after list leads back to itself.\n' "$1"
}

problem_path_outside_note() {
  printf '%s: %s holds %s, which leaves the project root.\n' "$1" "$2" "$3"
}

problem_touches_missing_note() {
  printf '%s: touches %s, which does not exist.\n' "$1" "$2"
}

problem_creates_folder_missing_note() {
  printf '%s: creates %s, whose folder does not exist.\n' "$1" "$2"
}

problem_mark_orphan_note() {
  printf 'taken mark %s: names no brief in the folder.\n' "$1"
}

problem_mark_unreadable_note() {
  printf 'taken mark %s: not a session and a since line.\n' "$1"
}

problem_marks_unreadable_note() {
  printf 'taken marks %s: the folder cannot be read, so no brief is offered as ready until it can.\n' "$1"
}

# --- Refusals: the operation stops and changes nothing.

refuse_usage_note() {
  printf 'Usage: list | check | drafts [<level>] | draft <level> <name> <session> <file> (the file holds the summary on its first line, then the text, opening with its "# " title line; nothing is read from stdin) | take <brief> <session> | free <session> | held <session> | taken [<path>...] | left <session> | free-brief <brief> | done <brief> | wait <brief> <on> | waits <brief> | built <brief> <step> | rewrite <brief> <message> | save <message> <brief>... | convention <message> <name>... (a file of the conventions folder, named without its .md) | setting <message> (each message one line) | changed <session>\n'
}

refuse_wait_self_note() {
  printf '%s cannot wait on itself.\n' "$1"
}

refuse_wait_cycle_note() {
  printf '%s cannot wait on %s: %s already waits on it, directly or through others, so neither could ever start.\n' "$1" "$2" "$2"
}

refuse_wait_cycle_unknown_note() {
  printf '%s: whether waiting on %s would close a cycle cannot be told, so it was not changed.\n' "$1" "$2"
}

refuse_wait_unwritten_note() {
  printf '%s: its after list could not be written, so it was not changed.\n' "$1"
}

refuse_awaited_missing_note() {
  printf '%s waits on %s, which is no brief in the folder, so whether its wait is over cannot be told.\n' "$1" "$2"
}

refuse_marks_unreadable_note() {
  printf 'The marks folder %s cannot be read, so which briefs are taken cannot be told.\n' "$1"
}

refuse_marks_unwritable_note() {
  printf 'The marks folder %s cannot be written, so no brief can be taken, freed or finished.\n' "$1"
}

refuse_mark_not_placed_note() {
  printf 'The taken mark for %s could not be put in place, so the brief was not taken.\n' "$1"
}

refuse_hidden_copy_left_note() {
  printf 'The hidden copy %s could not be removed; it is never read as a mark or a brief, and can be deleted by hand.\n' "$1"
}

refuse_held_unreadable_note() {
  printf 'The taken mark for %s cannot be read, so which briefs a session holds cannot be told; free it.\n' "$1"
}

refuse_taken_mark_unreadable_note() {
  printf 'The taken mark for %s cannot be read, so who holds it, and where they work, cannot be told; free it.\n' "$1"
}

refuse_left_mark_unreadable_note() {
  printf 'The taken mark for %s cannot be read, so what a session leaves behind cannot be told; free it.\n' "$1"
}

refuse_left_writer_unreadable_note() {
  printf '%s: its written-by cannot be read, so what a session leaves behind cannot be told.\n' "$1"
}

refuse_left_steps_unreadable_note() {
  printf '%s: its file cannot be read, so how many of its steps are built cannot be told.\n' "$1"
}

refuse_places_unreadable_note() {
  printf '%s: its touches or creates list cannot be read, so where it is worked on cannot be told.\n' "$1"
}

refuse_path_outside_note() {
  printf '%s leaves the project root, so no brief can work there.\n' "$1"
}

refuse_bad_name_note() {
  printf '"%s" is not a brief name (lower-case letters, digits and hyphens).\n' "$1"
}

refuse_bad_level_note() {
  printf '"%s" is not a level; the levels are %s.\n' "$1" "$2"
}

refuse_bad_session_note() {
  printf '"%s" is not a session id (letters, digits and hyphens).\n' "$1"
}

refuse_no_brief_note() {
  printf 'There is no brief named %s.\n' "$1"
}

refuse_name_in_levels_note() {
  printf '%s is found in more than one level (%s), so which is meant cannot be told.\n' "$1" "$2"
}

refuse_waiting_note() {
  printf '%s waits on: %s; it cannot be taken until those are done.\n' "$1" "$2"
}

refuse_no_briefs_folder_note() {
  printf 'There is no briefs folder at %s.\n' "$1"
}

refuse_taken_note() {
  printf '%s is taken by session %s since %s.\n' "$1" "$2" "$3"
}

refuse_mark_unreadable_note() {
  printf 'The taken mark for %s cannot be read; free it before taking the brief.\n' "$1"
}

refuse_header_unreadable_note() {
  printf '%s: its after list cannot be read, so no brief was changed.\n' "$1"
}

# The character is HEADER_US, named by its code; the caller has loaded the
# header reader that sets it.
refuse_row_unreadable_note() {
  printf '%s: a header value holds a character the organizer cannot read (the control character %s), so the briefs cannot be read until it is taken out.\n' "$1" "$(printf '0x%02X' "'$HEADER_US")"
}

refuse_brief_unreadable_note() {
  printf '%s: its file cannot be read, so the briefs cannot be listed.\n' "$1"
}

refuse_check_unfinished_note() {
  printf 'The check could not be finished, so which briefs have problems cannot be told.\n'
}

refuse_list_unfinished_note() {
  printf 'The list could not be finished, so which briefs are ready cannot be told.\n'
}

refuse_drafts_unfinished_note() {
  printf 'The drafts could not be listed, so which drafts stand cannot be told.\n'
}

# --- Refusals of a new draft: nothing is written.

refuse_no_level_folder_note() {
  printf 'There is no %s folder in the briefs folder %s; the level folders are made by hand, so no draft was written.\n' "$1" "$2"
}

refuse_draft_name_taken_note() {
  printf 'A brief or draft named %s already stands in %s, so no draft was written.\n' "$1" "$2"
}

refuse_draft_name_in_no_level_note() {
  printf 'A file named %s already lies directly in the briefs folder, so no draft was written.\n' "$1"
}

refuse_draft_no_file_note() {
  printf 'There is no file %s to read the draft from, so no draft was written.\n' "$1"
}

refuse_draft_unreadable_file_note() {
  printf 'The file %s is not a plain file that can be read, so no draft was written.\n' "$1"
}

refuse_draft_no_summary_note() {
  printf 'No summary was handed in: the first line read is the draft'\''s summary, so no draft was written.\n'
}

refuse_draft_bad_summary_note() {
  printf 'The summary cannot stand on the header'\''s one line as written (it holds a control character, opens with a space, or is a lone > or | that reads as a folded block), so no draft was written.\n'
}

refuse_draft_no_title_note() {
  printf 'The draft'\''s text, on the lines after the summary, must open with its "# " title line, so no draft was written.\n'
}

refuse_draft_not_written_note() {
  printf 'The draft %s could not be written, so nothing was.\n' "$1"
}

# --- Refusals of an action that only commits: nothing is committed.

refuse_commit_message_note() {
  printf 'The message must be one line a header can hold (no line break or other control character, no leading space, not a lone > or |), so nothing was committed.\n'
}

refuse_no_step_note() {
  printf '%s has no step %s, so nothing was committed.\n' "$1" "$2"
}

refuse_step_unbuilt_note() {
  printf '%s: step %s holds no built mark, so nothing was committed.\n' "$1" "$2"
}

refuse_steps_unreadable_note() {
  printf '%s: its file cannot be read, so whether step %s is built cannot be told, and nothing was committed.\n' "$1" "$2"
}

refuse_no_kept_brief_note() {
  printf 'No brief named %s stands in the briefs folder, and git tracks none, so nothing was committed.\n' "$1"
}

refuse_no_convention_note() {
  printf '"%s" is no file of the conventions folder %s, so nothing was committed.\n' "$1" "$2"
}

# --- The lock every action that writes or commits takes.

refuse_action_unlocked_note() {
  printf 'The organizer'\''s lock could not be taken, so nothing was changed.\n'
}

# --- The commits. A subject opens with the brief's name and the action, so the
# history reads as which brief each commit is about.

commit_take_subject() { printf '%s: taken\n' "$1"; }
commit_wait_subject() { printf '%s: waits on %s\n' "$1" "$2"; }
commit_draft_subject() { printf '%s: drafted\n' "$1"; }
commit_done_text_subject() { printf '%s: its last text, before done\n' "$1"; }
commit_done_subject() { printf '%s: done, and taken out of the briefs that waited on it\n' "$1"; }
commit_built_subject() { printf '%s: step %s built\n' "$1" "$2"; }
# The session's own message follows the names and the action. The names
# given to save and convention come as one argument, joined by the caller.
commit_rewrite_subject() { printf '%s: rewritten; %s\n' "$1" "$2"; }
commit_save_subject() { printf '%s: saved; %s\n' "$1" "$2"; }
commit_convention_subject() { printf '%s: convention saved; %s\n' "$1" "$2"; }
commit_setting_subject() { printf '%s: setting saved; %s\n' "$1" "$2"; }

# Each names the briefs, the conventions or the config file whose files were
# not committed. What stands on disk is what an action wrote, or what a
# session wrote before an action that only commits.
commit_ignored_note() {
  printf '%s: not committed, as git ignores where it lies; what stands on disk stays.\n' "$1"
}

commit_outside_note() {
  printf '%s: not committed, as the briefs folder lies outside the project'\''s repository; what stands on disk stays.\n' "$1"
}

commit_conventions_outside_note() {
  printf '%s: not committed, as the conventions folder lies outside the project'\''s repository; what stands on disk stays.\n' "$1"
}

commit_git_locked_note() {
  printf '%s: not committed, as another process holds git'\''s lock on the project'\''s index; what stands on disk stays, and the next action that names it commits it.\n' "$1"
}

commit_failed_note() {
  printf '%s: not committed, as the commit failed; what stands on disk stays, and the next action that names it commits it.\n' "$1"
}

commit_unchanged_note() {
  printf '%s: nothing to commit; it stands as committed.\n' "$1"
}

commit_no_config_note() {
  printf 'There is no %s at the project'\''s root, so nothing was committed.\n' "$1"
}

refuse_done_uncommitted_note() {
  printf '%s: its last text could not be committed, so it was not finished.\n' "$1"
}

# --- The list. Every brief's line carries its level after its name, so the
# order read off the levels shows on the line itself.

list_problems_heading() { printf 'Problems:\n'; }
list_ready_heading() { printf 'Ready now:\n'; }
list_waiting_heading() { printf 'Waiting:\n'; }
list_taken_heading() { printf 'Taken:\n'; }
list_unwritten_heading() { printf 'Not yet written:\n'; }

list_ready_line() {
  printf -- '- %s [%s] — %s\n' "$1" "$2" "$3"
}

list_same_place_taken_line() {
  printf '  same place as taken %s (%s)\n' "$1" "$2"
}

list_waiting_line() {
  printf -- '- %s [%s] — waits on: %s\n' "$1" "$2" "$3"
}

list_taken_line() {
  printf -- '- %s [%s] — taken %s ago (session %s)\n' "$1" "$2" "$3" "$4"
}

list_problem_line() {
  printf -- '- %s\n' "$1"
}

# One level's count of drafts, and the drafts named where the list names them.
list_unwritten_count_line() {
  printf -- '- [%s] %s\n' "$1" "$2"
}

list_unwritten_named_line() {
  printf -- '- [%s] %s — %s\n' "$1" "$2" "$3"
}

# --- The drafts, listed in full.

# Said on stderr where the check found problems, so a status of 1 with the
# drafts alone, or nothing, is never left unexplained.
drafts_problems_note() {
  printf 'The check found problems, and any draft among them is left out; the organizer'\''s check or list shows them.\n'
}

drafts_line() {
  printf -- '- %s [%s] — %s\n' "$1" "$2" "$3"
}

# --- What a session leaves behind: where each brief or draft stands.

left_taken_words() { printf 'taken by %s' "$1"; }
left_draft_at_words() { printf 'draft at %s' "$1"; }
left_brief_at_words() { printf 'brief at %s' "$1"; }
left_draft_in_no_level_words() { printf 'draft in no level'; }
left_brief_in_no_level_words() { printf 'brief in no level'; }

# Where a brief stands, and how many of its steps are built of all it has.
left_steps_words() { printf '%s, steps built %s of %s' "$1" "$2" "$3"; }

# --- The skill's hook. The notes go to the model, which never sees what the
# hook showed the user, so each says what was shown rather than repeating it.

skill_list_shown_note() {
  printf 'The organizer'\''s list of briefs (%s lines) has been shown to the user above, exactly as printed.\n' "$1"
}

skill_organizer_unrunnable_note() {
  printf 'The organizer could not be run: %s is missing or not executable.\n' "$1"
}

skill_unrunnable_shown_note() {
  printf 'The organizer could not be run, and the reason has been shown to the user above.\n'
}

skill_name_unreadable_note() {
  printf 'The organizer'\''s skill hook cannot read the skill'\''s name from %s.\n' "$1"
}

# --- The turn reminder. Each line goes into the model's context, every turn
# of a session holding a brief.

# Finished once nothing is left to do around it, never the moment its steps
# are built: a session that looks around its work after the last step would
# otherwise finish the brief first, and have no brief left to look for.
#
# How a session closes is the workflow's to say, so the reminder points there
# rather than restating it. Said here and not after done: once done deletes
# the brief, the session holds none, and this reminder is no longer sent.
turn_held_note() {
  # shellcheck disable=SC2016 # The backticks are Markdown for the session, not a command.
  printf 'You are working on `%s` (taken %s ago). Once it is built and nothing is left to do around it, finish it with the organizer'\''s `done` and commit the paths it prints. Then close as "Ending a session" in the workflow'\''s s5-close.md says.\n' "$1" "$2"
}

turn_unknown_note() {
  printf 'The organizer could not tell which brief this session holds, if any.\n'
}

# --- The change notice, said in the turn reminder after the lines above. A
# line names a brief and where it changed, never a word of its text. The
# words are the operator's; they say "read" where the kit knows only what the
# last turn compared.

turn_changed_note() {
  # shellcheck disable=SC2016 # The backticks are Markdown for the session, not a command.
  printf '`%s` changed since you last read it: %s.\n' "$1" "$2"
}

turn_gone_note() {
  # shellcheck disable=SC2016 # The backticks are Markdown for the session, not a command.
  printf '`%s` is gone since you last read it: finished, or removed.\n' "$1"
}

turn_changes_unknown_note() {
  printf 'The organizer could not tell whether a brief that this session'\''s brief names changed since the last turn.\n'
}

# Where a brief changed, one part each, and the parts joined into one list.
notice_header_words() { printf 'its header'; }
notice_heading_words() { printf 'the "%s" section' "$1"; }
notice_decision_words() { printf 'decision %s' "$1"; }
notice_step_words() { printf 'step %s' "$1"; }

notice_places_words() {
  local joined="$1" part
  shift
  for part in "$@"; do
    joined+=", $part"
  done
  printf '%s' "$joined"
}

# Each goes to stderr, and the turn reminder says the could-not-tell line.

refuse_kept_unreadable_note() {
  printf 'The kept copies folder %s cannot be read, so which briefs changed cannot be told.\n' "$1"
}

refuse_kept_unwritable_note() {
  printf 'The kept copies folder %s cannot be written, so which briefs changed cannot be told.\n' "$1"
}

refuse_notice_name_twice_note() {
  printf '%s stands in more than one place in the briefs folder, so whether it changed cannot be told.\n' "$1"
}

refuse_notice_held_unreadable_note() {
  printf 'A brief that session %s holds cannot be read, so which briefs it names cannot be told.\n' "$1"
}

refuse_notice_unreadable_note() {
  printf '%s: its file or its kept copy cannot be read, so whether it changed cannot be told.\n' "$1"
}

# Said where a session's marks were freed and its copies were not; the copies
# are never compared once the session holds no brief.
refuse_kept_left_note() {
  printf 'The kept copies %s could not be removed; they can be deleted by hand.\n' "$1"
}

# --- The session-end hook. Each goes to stderr; nothing a session end prints
# reaches the model.

end_no_session_note() {
  printf 'The organizer'\''s session-end hook found no session id in the event, so no brief was freed.\n'
}

end_not_freed_note() {
  printf 'The organizer could not free the briefs session %s holds; free them with the organizer'\''s free.\n' "$1"
}

# --- Ages, by the unit format_age picked.

age_minutes_words() { printf '%s min' "$1"; }
age_hours_words() { printf '%s h' "$1"; }
age_days_words() { printf '%s d' "$1"; }
