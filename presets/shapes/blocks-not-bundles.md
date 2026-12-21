---
enforce: [before-thinking, before-finishing]
work: [shape]
summary: Ship the smallest unit that stands alone, and never let it know who uses it.
---

# Blocks, not bundles

Build from small independent blocks. Each one ships, versions, and is replaced by
itself.

- Split at the seam where a piece could be useful on its own — not where it is convenient today.
- Where there is no seam, there is no block: a split follows a boundary
  rather than making one.
- A shared subject is not a shared shape. A piece built around one consumer's
  data model is that consumer's, however general its topic sounds.
- Split early rather than late. An early split is paid once and in the open;
  a late one is paid in copies.
- "They are always used together" is a reason to compose them, not to ship them as one.
- A piece that joins two kinds is two pieces. Its general part sits with
  the kind it makes. The assembly sits in the lowest module that sees every
  part it joins.
- A block may know the layers beneath it and nothing of those above — not
  their names, not where they sit, not the system it is part of.
- A block may declare what it *needs* — as a contract it accepts, not a place it expects to find one.
- An orchestrator only wires and sequences work it does not own, as a
  file or as a block of its own. It moves from step to step, waits,
  retries, stops and collects the results.
- Everything the caller decides comes in through the call. The
  orchestrator never learns who calls it, or what the work does.
- Where two places run work the same way, that way of running becomes
  an orchestrator of its own. Each place then gives it only its own
  work.
  - Example: a job queue keeps, retries and times out any caller's
    jobs, and knows none of them.
- Where a dependency must be named, name it once, in one place, and let the location be configurable.
- A consumer holds what makes it itself, and nothing else: its own flows,
  its rules, the parts nothing else could supply. Everything generic
  underneath comes from the shared modules.
- Reaching an outside service directly goes around the shared modules
  rather than extending them.
