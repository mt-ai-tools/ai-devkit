---
enforce: [before-finishing]
work: [write, talk]
summary: An entry is the most general shape the project settled, never how the code does it; a convention entry states what must hold, a guidance entry what a builder does by default.
---

# Write conventions and guidance

The project keeps two kinds of entry. A convention entry states what
must hold. A guidance entry states what a builder does by default,
where nothing written says otherwise.

- An entry holds what the project settled, nothing more: the most
  general shape that holds across the project, never how the code does
  it today. One case of that shape is not an entry of its own.
- An entry that would need rewriting when a library, a protocol or a
  number changes holds mechanism, not a settled shape. A unit, a count,
  a field name, a library or a protocol in the sentence is the tell.
- A convention entry forbids something a contributor might otherwise
  reasonably do. One that forbids nothing is describing a habit. A
  guidance entry forbids nothing.
- An entry stays while what it settled does. A check that enforces a
  convention never replaces its entry: checks are loosened and lost,
  and only the entry says the check was right.
- A proposed entry is its exact final text, one demand or one default
  per line, each line already held to the bar above. What misses the
  bar is not proposed.
