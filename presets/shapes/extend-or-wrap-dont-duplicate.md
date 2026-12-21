---
enforce: [before-thinking, before-finishing]
work: [shape, write]
summary: Each concern is done one way; when it almost fits, extend it or wrap it, never fork, copy or add a second.
---

# Extend or wrap, don't duplicate

- A concern is done one way across the whole project. A case that does not fit changes that way for everyone, never adds a second way beside it.
- Never copy an implementation to tweak one detail: duplicates diverge and multiply maintenance.
- Where the addition is not the original's concern, wrap it: a new unit that calls the original and adds around it, copying none of it.
- A wrapper may add nothing yet. A unit that names a job of its own and hands all of it to a generic unit is a wrapper, not a second name: the generic unit's name says what it does, the wrapper's says what it is for. A job is its own where it could come to need what the generic unit does not do. Two units that do one job under two names are still a second way.
- The original may be bent to take its wrapper, cleanly. The bend is made for the wrapper but shaped so anything else could use it the same way: an option, a pass-through, a hook. It never names the wrapper, and never fits only it.
- Changing what the original does for everyone is extending it, done in the original.
- A wrapper's work is done once. A part inside the wrapper never does that work again.
