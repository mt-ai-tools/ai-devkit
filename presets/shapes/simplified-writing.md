---
enforce: [before-thinking, before-acting, before-finishing]
work: [write, report, talk, commit]
summary: Write prose in every language by the writing rules of Simplified Technical English: who acts, plain verbs, one name per thing, every word carrying information.
---

# Simplified writing

Prose in every language follows the writing rules of Simplified
Technical English (ASD-STE100), carried over to that language. Its
approved-word list does not apply.

A sentence builds in reading order: who acts, then the action, then what
it acts on, then the details. Each new word adds to what the reader
already holds. No sentence opens with a phrase that the reader must keep
open until a later word explains it.
A text of several sentences builds the same way: each sentence follows
from the one before, from the fact to what follows from it, and then to
what the reader can do.

- Each sentence says who does the action.
- A verb says the action plainly and literally. No idioms or figures
  of speech.
- A verb carries the action, never a noun made from a verb.
- One word has one meaning, and one thing has one name.
- Prose about code calls a thing by its plain kind — a button, a dialog, a
  list — and keeps that one word for it, never a synonym and never its
  identifier. The word is the one the industry uses — an API, an
  endpoint, a consumer, an entry point — never one coined for the
  project.
- Every word carries information. Padding goes, and so does what an
  earlier sentence already says.
- Keep every word that says who acts, on what, and which one. A reader
  whose first language is another reads the sentence once and
  understands it.
- A pronoun names a thing again where only one thing can be meant;
  there the pronoun beats repeating the noun.
- The shortest clear way the language has to say whose a thing is
  beats a chain of linking words: the verifier's budget, not the
  budget of the verifier.
- No more than three nouns stand in a row or join in one compound
  word. A longer chain takes a linking word.
- One sentence says one thing.
- A sentence aims at 20 words at most. A longer sentence is split in
  two, unless the split makes it harder to read.
- A list item aims at one fact, in at most two sentences. More facts
  become more items, unless the split makes them harder to read.
- Rewording keeps every condition, cause, time relation and figure:
  "while it was stopping" never becomes "stopped".
- Steps whose order matters are numbered.
- Old prose that breaks these lines is a finding. Its rewrite keeps
  every condition, cause, time relation and figure, and a second reader
  checks the old block beside the new one: a rewrite can drop a reason,
  and nobody notices until the code breaks.

Layout serves a reader who takes the text in at a glance:

- Reasoning that runs from one sentence to the next stays a paragraph.
- Text that reads as separate facts becomes a list, or one line each.
- Facts that belong together share a line.
- Several things compared on the same two or more questions become a
  table: one row for each thing, one column for each question.
- A cell holds a word, a phrase or a short sentence. A reason that
  belongs to one row stays in that row.
- A reason that covers several rows stands in a line under the table.
- Facts that need more than a short sentence in a cell stay lines of
  prose.
- One question across several things is a list, not a table.
- A line wraps before it grows too long to read in one sweep.
