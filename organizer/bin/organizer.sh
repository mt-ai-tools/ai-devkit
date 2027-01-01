#!/usr/bin/env bash
# The organizer's one entry — a thin orchestrator: it finds the briefs folder,
# the project root and the marks folder, asks the clock where an operation
# needs now, and hands each subcommand to the concern that holds it.
#
#   list                      the check's problems, then ready, waiting, taken,
#                             and how many drafts each draft level holds
#   check                     the check's problems alone
#   drafts [<level>]          every draft, or one level's, one line each
#   draft <level> <name> <session> <file>
#                             write a new draft into a level, written by a
#                             session, and commit it, printing the path it
#                             wrote; the file hands in the summary on its
#                             first line, then the draft's text, opening with
#                             its "# " title line
#   take <brief> <session>    mark a ready brief, or a draft, taken by a
#                             session, and commit the brief where it changed
#   free <session>            free every brief a session holds, and let its
#                             kept copies go
#   held <session>            the briefs a session holds and for how long,
#                             one "<brief><TAB><age>" line each
#   taken [<path>...]         the briefs sessions hold, one
#                             "<brief><TAB><session>" line each; given paths,
#                             only those working where any of them lies
#   left <session>            the briefs and drafts a session wrote or holds,
#                             one "<name><TAB><where it stands>" line each
#   free-brief <brief>        free one brief, whoever holds it
#   done <brief>              commit a brief's last text, finish it, and
#                             commit its removal and its waiters, printing
#                             every path it changed
#   wait <brief> <on>         write into a brief that it waits on another,
#                             and commit it, printing the path it changed
#   waits <brief>             the briefs a brief waits on, one a line
#   built <brief> <step>      commit a brief once the session wrote a step's
#                             built mark into it
#   rewrite <brief> <message> commit a brief the session wrote or rewrote,
#                             wherever it lies and lay, with every brief that
#                             waits on it
#   save <message> <brief>... commit the briefs named, as they stand
#   convention <message> <name>...
#                             commit the conventions' files named, each by its
#                             name in the conventions folder, without its .md
#   guidance <message> <name>...
#                             commit the guidance files named, each by its
#                             name in the guidance folder, without its .md
#   setting <message>         commit the config file, as it stands
#   changed <session>         one line for each brief that the session's taken
#                             briefs name and that changed since its last
#                             turn, saying where; the turn reminder's notice
#
# Each message is one line of the session's own words, and follows the
# commit's subject.
#
# Status: 0 when it did what was asked and found nothing wrong; 1 for a
# refusal, a problem the check found, or a usage it does not know. One
# non-zero status throughout, so whatever runs it need tell only success from
# anything else. A config file the kit refuses stops it with the config
# reader's own reason, before any operation runs.
#
# Every command that writes a brief, a draft or a mark runs under the
# organizer's one lock and commits what it changed; so does every command that
# only commits, and none of them writes a file. None pushes. The reading
# commands and the frees take no lock and commit nothing, so a session freeing
# its briefs never waits on another's action. Nor does the notice, which
# writes only the session's own kept copies, so a turn never waits either.
set -euo pipefail
shopt -s inherit_errexit

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tool_root="$(cd "$here/.." && pwd)"
. "$tool_root/../lib/readers/config.sh"
. "$tool_root/lib/words.sh"
. "$tool_root/lib/clock.sh"
. "$tool_root/lib/briefs.sh"
. "$tool_root/lib/marks.sh"
. "$tool_root/lib/check.sh"
. "$tool_root/lib/list.sh"
. "$tool_root/lib/drafts.sh"
. "$tool_root/lib/draft.sh"
. "$tool_root/lib/done.sh"
. "$tool_root/lib/taken.sh"
. "$tool_root/lib/left.sh"
. "$tool_root/lib/wait.sh"
. "$tool_root/lib/actions.sh"
. "$tool_root/lib/commit-actions.sh"
. "$tool_root/lib/kept.sh"
. "$tool_root/lib/notice.sh"

usage() {
  refuse_usage_note >&2
  exit 1
}

# Each resolved into a variable before use, never inline as an argument: a
# failing command substitution inside an argument does not end the script,
# so a refused config file would otherwise reach an operation as an empty
# path. A plain assignment does end it.
plans="$(get_config_path AIDK_PLANS)"
root="$(get_project_root)"
organizer_dir="$(get_config_path AIDK_ORGANIZER)"
marks="$(marks_dir "$organizer_dir")"
kept="$(kept_dir "$organizer_dir")"

# A missing briefs folder is refused rather than listed as empty: an empty
# list would read as nothing to do, when the folder was never found.
if [ ! -d "$plans" ]; then
  refuse_no_briefs_folder_note "$plans" >&2
  exit 1
fi
# One that is there but cannot be listed is refused here too, with the
# collection reader's reason, before any operation runs, and so is any of its
# level folders: an operation that only looks a brief up by name would
# otherwise refuse it as unknown, naming the wrong cause. Every listing of the
# briefs refuses it again on its own.
list_brief_entries "$plans" >/dev/null || exit 1

command="${1:-}"
[ "$#" -gt 0 ] && shift

case "$command" in
  list)
    [ "$#" -eq 0 ] || usage
    now="$(get_now)"
    list_briefs "$plans" "$root" "$marks" "$now"
    ;;
  check)
    [ "$#" -eq 0 ] || usage
    list_problem_lines "$plans" "$root" "$marks"
    ;;
  drafts)
    [ "$#" -le 1 ] || usage
    list_drafts "$plans" "$root" "$marks" "$@"
    ;;
  draft)
    [ "$#" -eq 4 ] || usage
    # The standard input is shut off, so a file named /dev/stdin hands in
    # nothing: the draft's text comes from a file, never from a pipe.
    run_organizer_action draft_action "$plans" "$root" "$1" "$2" "$3" "$4" </dev/null
    ;;
  take)
    [ "$#" -eq 2 ] || usage
    run_organizer_action take_action "$plans" "$root" "$marks" "$1" "$2"
    ;;
  free)
    [ "$#" -eq 1 ] || usage
    free_session "$marks" "$1"
    # The marks are freed first, and copies left behind do not undo that: the
    # notice never reads them once the session holds no brief.
    free_session_copies "$kept" "$1" || true
    ;;
  held)
    [ "$#" -eq 1 ] || usage
    now="$(get_now)"
    list_held_briefs "$marks" "$1" "$now"
    ;;
  taken)
    list_taken_briefs "$plans" "$marks" "$@"
    ;;
  left)
    [ "$#" -eq 1 ] || usage
    list_left_briefs "$plans" "$marks" "$1"
    ;;
  free-brief)
    [ "$#" -eq 1 ] || usage
    free_brief "$marks" "$1"
    ;;
  done)
    [ "$#" -eq 1 ] || usage
    run_organizer_action done_action "$plans" "$root" "$marks" "$kept" "$1"
    ;;
  wait)
    [ "$#" -eq 2 ] || usage
    run_organizer_action wait_action "$plans" "$root" "$1" "$2"
    ;;
  waits)
    [ "$#" -eq 1 ] || usage
    list_awaited_briefs "$plans" "$1"
    ;;
  built)
    [ "$#" -eq 2 ] || usage
    run_organizer_action built_action "$plans" "$root" "$1" "$2"
    ;;
  rewrite)
    [ "$#" -eq 2 ] || usage
    run_organizer_action rewrite_action "$plans" "$root" "$1" "$2"
    ;;
  save)
    [ "$#" -ge 2 ] || usage
    run_organizer_action save_action "$plans" "$root" "$@"
    ;;
  convention)
    [ "$#" -ge 2 ] || usage
    conventions="$(get_config_path AIDK_CONVENTIONS)"
    run_organizer_action collection_action "$conventions" conventions convention "$root" "$@"
    ;;
  guidance)
    [ "$#" -ge 2 ] || usage
    guidance="$(get_config_path AIDK_GUIDANCE)"
    run_organizer_action collection_action "$guidance" guidance guidance "$root" "$@"
    ;;
  setting)
    [ "$#" -eq 1 ] || usage
    run_organizer_action setting_action "$root" "$1"
    ;;
  changed)
    [ "$#" -eq 1 ] || usage
    tell_changed_briefs "$plans" "$marks" "$kept" "$1"
    ;;
  *)
    usage
    ;;
esac
