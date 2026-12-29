---
enforce: [before-finishing]
work: [write]
summary: Every block that ships on its own ships a README saying what it is and where it stops.
---

# Ship READMEs

- A README holds only what hurts when it is missing. What the code
  already shows stays out.
- The opening is a noun phrase stating the block's role — not what it is like,
  not what it does. Coarse enough to stay true as the block grows.
- Then where it stops: what it does not depend on, know, or own. Write only
  what you would defend — a boundary the block should fail review for
  breaking, never a fact about today's contents. Why it stops there stays
  out.
- Then short factual lines too local for a convention: the block's own
  choices — what it chose where another way was open, never why — and
  what holds for its parts in general, never a list of them.
- Never the workings of one piece of code: that is a why-comment beside it.
- A claim the code does not show is left out rather than guessed.
- Where a block does nothing until something is supplied that its code
  cannot demand, such as a database role made outside it or another block
  mounted first, the same line says what it needs — the kind of thing, never
  where to find it.
- `## Develop` closes with the commands the project is run by, written exactly
  as they are typed. A block with nothing to run omits the section.
- Nothing else: no inventory, no history. One exception: a fact recorded
  nowhere else may stay, wherever it sits, until it has a proper home — a
  misplaced fact is a smaller debt than a lost one.
- It grows with the block. A name held for a block that ships nothing yet
  owes only its heading. The opening arrives with the first thing that
  ships, the rest with the content it would describe, never ahead of it.
