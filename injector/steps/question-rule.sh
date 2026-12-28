#!/usr/bin/env bash
# Close the turn's advice with the rule for a question, quoted from the rule
# file. Printed every turn rather than on a guess: whether a prompt is a
# question is the model's to judge, with the whole prompt in view, and this
# step only makes sure the rule is in view at that moment — last, where it is
# read closest to the prompt.
#
# The line is the rule's own summary, quoted as every other line this tool
# prints is. Written out here instead it would be a second copy of policy,
# free to drift from the rule while reading as it — which is what it had done.
#
# Usage: <rules-dir> <shapes-dir>
set -euo pipefail
shopt -s inherit_errexit

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
tool_root="$(cd "$here/.." && pwd)"
. "$tool_root/lib/entry-format.sh"

# The rule whose moment a question is, looked for in each folder given, the
# first holding it winning. Folders that do not hold it get no line: the advice
# is that rule's, and this step has none of its own.
QUESTION_RULE="answer-dont-implement"

rule_file=""
for dir in "$@"; do
  [ -f "$dir/$QUESTION_RULE.md" ] || continue
  rule_file="$dir/$QUESTION_RULE.md"
  break
done
[ -n "$rule_file" ] || exit 0

# A rule file that cannot be read refuses the turn, with the reader's reason
# on stderr, rather than dropping the line unseen.
row="$(entry_frontmatter_row "$rule_file")" || exit 2
IFS="$ENTRY_US" read -r _ _ summary <<<"$row"
[ -n "${summary:-}" ] || exit 0

echo
echo "If this prompt is a question, the rule for that moment:"
printf -- '- %s — %s\n' "$QUESTION_RULE" "$summary"
