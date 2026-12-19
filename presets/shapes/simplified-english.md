---
enforce: [before-acting, before-finishing]
work: [write, report, talk, commit]
summary: Write prose in Simplified Technical English: who acts, plain verbs, one name per thing, every word carrying information.
---

# Simplified English

Prose follows the writing rules of Simplified Technical English
(ASD-STE100). Its approved-word list does not apply.

- Each sentence says who does the action.
- A verb is one plain word. No two-word verbs, idioms or figures of
  speech.
- A verb carries the action, never a noun made from a verb.
- One word has one meaning, and one thing has one name.
- Prose about code calls a thing by its plain kind — a button, a dialog, a
  list — and keeps that one word for it, never a synonym and never its
  identifier.
- Every word carries information. Padding goes, and so does what an
  earlier sentence already says.
- Leave out only words the reader can fill in. Keep every word that
  says who acts, on what, and which one.
- A pronoun names a thing again where only one thing can be meant.
- A short possessive beats an "of" chain: the verifier's budget, not
  the budget of the verifier.
- No more than three nouns stand in a row. A longer chain takes a
  preposition.
- One sentence says one thing.
- A sentence aims at 20 words at most. A longer sentence is split in
  two, unless the split makes it harder to read.
- A list item aims at one fact, in at most two sentences. More facts
  become more items, unless the split makes them harder to read.
- Rewording keeps every condition, cause, time relation and figure:
  "while it was stopping" never becomes "stopped".
- Steps whose order matters are numbered.
- This binds new and changed prose only. Old prose changes only where a
  judge checks each block: a rewrite can drop a reason, and nobody
  notices until the code breaks.

Layout serves a reader who takes the text in at a glance:

- Reasoning that runs from one sentence to the next stays a paragraph.
- Text that reads as separate facts becomes a list, or one line each.
- Facts that belong together share a line.
- A line wraps before it grows too long to read in one sweep.
