---
description: Sweeping and reviewing a brief, the operator's look at changed screens, closing a brief, and pausing or ending the session.
---

# Close

## Sweeping a brief
When: the last step of a brief is committed.
Do, in rounds, until a round finds nothing that belongs to the brief:
1. The cleanup look: what should be moved, changed, deleted or
   updated now that the work is done.
2. The use look: every place that should now use what the brief
   added, meaning code still doing the same job by hand, older copies
   of it, and workarounds, comments and drafts waiting for it. Only
   the same job, never "could also use it".
3. The session sorts each find as s1-intake.md says.
Don't:
- After three rounds that still find something in the brief, the
  session stops and gives the operator the list.

## Reviewing a brief
When: the sweep comes back empty.
Do, in this order:
1. The session asks the operator: "Review before closing? <steps>
   steps, <repositories> repositories, <reviewers> reviewers." The
   reviewers are counted as the review command sizes them.
2. On yes, the session runs the review command over the brief's
   commits, as the brief records them, with the brief's decisions.
Don't:
- No review runs without the operator's yes.

## Reviewing small fixes
When: small fixes committed outside any brief reach five, or the
  session is about to end with any.
Do:
- The session asks the operator: "Review the <count> small fixes?
  <reviewers> reviewers."
- On yes, the session runs the review command over their commits.

## Looking at changed screens
When:
- the operator said no to a brief's review; or
- a review's fixes are committed; or
- a draft taken as small work is fixed and committed; or
- a small fix outside any brief or draft that changed a screen
  is committed.
Do, in this order:
1. The session lists the files changed by every commit made
   for the brief, the draft or the small fix:
   - the commits its built marks record;
   - the commits the review's notes name;
   - each other commit the session made for it.
   A commit the session cannot place counts as made for it.
2. From those files, the session lists each changed screen. It
   adds each changed shared piece that draws, with one screen
   that shows it.
3. Where the list is empty, the session says so and continues.
4. The session gives the operator the list. For each screen it
   says:
   - where the screen opens on a running copy that holds those
     commits;
   - what changed on it;
   - how to reach the changed state: what to press, what to
     type, which width to try.
   It waits for the operator's answer.
5. The session sorts what the operator finds wrong as
   s1-intake.md says.
6. The session runs these steps again over each fix that
   changes a screen. It counts each such fix among the small
   fixes to review.
Don't:
- The session doesn't finish the brief or draft, or call the
  small fix done, before the operator answers.
- The session doesn't take the list from a builder's or a
  fixer's report. A report ends with the session's memory,
  and a commit does not.
- The look approves no test, and no test is written in its
  place. A fault the look finds is fixed as any fault, with
  the tests the ship-checks shape owes.

## Closing a brief
When: the look at changed screens is done:
- it found no screen; or
- the operator answered, the session sorted every find, and
  every fix that changed a screen had its own look.
Do:
- The session finishes the brief with the organizer's done
  command, and commits what it changed.
- The session tells the operator what the brief built, as short as
  it allows.

## Pausing to compact
When: the kit's size note says the session is worth compacting, at
  any stage.
Do:
- The session finishes what is mid-change and waits for its
  subagents to report. Then it says to compact, in that reply or the
  next.
- The session ends its reply with: "Good point to compact:
  everything is written down. Type /compact, then go." Where a
  question to the operator is open, that question comes after this
  line and ends the reply.
- Where a settled answer is not written yet, the session writes it
  where it will be used before it gives the compact line.
- The session carries on at the operator's go.
Don't:
- The session says it once for each note: the operator may choose to
  go on.
- The session doesn't give the line where nothing is left for it to
  do: it follows "Ending a session" instead.
- The session doesn't act on a note from before the last compaction:
  that note measured the conversation the compaction replaced.

## Ending a session
When: a brief or draft is finished, or the session has nothing left to
  do.
Do:
- The session reads this file whole and does every section above that
  applies and isn't done yet.
- A session that waits for work another session is doing now stays
  open. It tells the operator what it waits for, and from which
  session.
- Where nobody is doing that work, the session warns the operator:
  what it waits for, that nobody has taken it, and what is lost or
  left behind if the session ends. It asks whether to build that work
  here, stay open or end, and the operator decides. On "end", it first
  writes the wait into its brief's `after` list.
- Before it says it can end, the session lists every brief and draft
  it leaves behind, from the organizer's left command: how far each
  got (written, taken, steps built of all) and in which session.
- Where any is left unbuilt and taken by nobody else, the session
  names it and its next step. The operator decides whether the
  session builds it or ends.
- Just before it says "It's safe to close this session.", the session
  frees every brief it holds with the organizer's free command. No
  hook frees them: a session that ends can be resumed.
- The session ends its report with "It's safe to close this
  session." only when everything it changed is committed, every small
  find is fixed, every bigger one has the operator's answer, no
  command it started is still running, and every review it started has
  finished with nothing it found left open; where any is not so, it
  says which instead. Reviews are named as the ones it started, so a
  session never runs rounds nobody asked for just to say it. It judges
  this alone: in a shared checkout no code can tell whose uncommitted
  changes are whose.
