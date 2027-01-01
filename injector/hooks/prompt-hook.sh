#!/usr/bin/env bash
# Claude Code UserPromptSubmit hook — the thin orchestrator for turn-start.
#
# It wires five concerns and holds none of their logic:
#   1. digest      — put the approach rules and shapes in front of the model
#                    before it plans.
#   2. conventions — name where the written ones live, so they are followed
#                    rather than rediscovered.
#   3. guidance    — name where the written defaults live, so a builder reads
#                    them before it builds.
#   4. workflow    — index the kit's workflow, so the stage at hand is read.
#   5. question    — close with the rule for a question turn, so it is the last
#                    thing read before the prompt.
#
# All five are advice. Nothing here blocks on what the prompt says, and that
# is deliberate: a stage that acted on a guess about what the operator meant
# would block work they asked for. The one refusal below is about this hook's
# own job, never about the prompt.
#
# Hook contract (Claude Code): a JSON event arrives on stdin; stdout is added to
# the model's context before the turn begins. The event is never read. Nothing
# printed depends on the prompt, so no JSON parser is needed and none can be
# missing. Whether a turn is a question is the model's to judge with the whole
# prompt in view — a word-list guess here missed often enough to be noise. The
# event is drained anyway, so the writer never meets a closed pipe — skipped
# on a terminal, where there is nothing to drain and waiting would hang.
#
# Fail closed: the rules and shapes are the point of this hook, so a turn they
# did not reach must not run. Any step that fails refuses the turn with
# exit 2. A step fails on a crash, a config file the kit refuses, a rules or
# shapes directory with nothing in it, or a workflow it cannot index. Claude
# Code honours exit 2: it withholds the prompt and shows the operator what
# went to stderr. The operator fixes the cause and sends the
# prompt again; until then the session does nothing, and that is the intent.
# Advice that silently went missing is worse than a session that stops and
# says so.
set -euo pipefail
shopt -s inherit_errexit

# The refusal is armed before anything is loaded, and on the way out rather
# than on an error: bash ends the script outright when a file it was told to
# load is missing, with an ordinary error and no ERR trap run — and Claude
# Code shows an ordinary error and then runs the turn anyway, without the
# rules. Any way out but a clean finish is therefore turned into a refusal.
# Where the words file itself is what is missing, the refusal has its own.
# shellcheck disable=SC2329 # The exit trap below calls it.
refuse_turn() {
  local status=$?
  [ "$status" -eq 0 ] && return
  if declare -F turn_refused_note >/dev/null; then
    turn_refused_note >&2
  else
    printf 'Injector hook failed: a part of the kit could not be loaded. Nothing runs until this is fixed.\n' >&2
  fi
  exit 2
}
trap refuse_turn EXIT

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tool_root="$(cd "$here/.." && pwd)"
. "$tool_root/lib/refusal.sh"
. "$tool_root/lib/entries-dir.sh"
. "$tool_root/lib/conventions-dir.sh"
. "$tool_root/lib/guidance-dir.sh"

[ -t 0 ] || cat >/dev/null

# Resolved into a variable before any step runs, never inline as a step's
# argument: a failing command substitution inside an argument does not end the
# script, so a refused config file would reach the digest as an empty path and
# be reported as missing rules, hiding the config reader's own reason. A plain
# assignment does end it, and the refusal above takes over.
rules_from="$(rules_dir)"
shapes_from="$(shapes_dir)"
conventions_from="$(conventions_dir)"
guidance_from="$(guidance_dir)"
workflow_from="$(cd "$tool_root/.." && pwd)/workflow"

"$tool_root/steps/entries-digest.sh" "$rules_from" "$shapes_from"

"$tool_root/steps/conventions-pointer.sh" "$conventions_from"

"$tool_root/steps/guidance-pointer.sh" "$guidance_from"

"$tool_root/steps/workflow-index.sh" "$workflow_from"

"$tool_root/steps/question-rule.sh" "$rules_from" "$shapes_from"
exit 0
