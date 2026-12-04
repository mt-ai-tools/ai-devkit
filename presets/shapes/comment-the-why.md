---
enforce: [before-acting, before-finishing]
work: [write]
summary: Comments explain why, not what — only where a reader would otherwise misread the code or change it unsafely.
---

# Comment the why

- Comment only where a reader would otherwise misread the code or change
  it unsafely.
- That is: a hidden constraint, trade-off or invariant; a fix for a
  specific bug; what is non-standard or ambiguous; why a number is what
  it is; an outside library's quirk.
- If changing or removing something carries a non-obvious risk you know today,
  comment the risk, so a future reader can judge whether it's safe to touch.
- Where a tempting alternative was tried or rejected, say which one and
  every reason it was rejected, so nobody walks back into the same hole.
- A comment that says why something is left out stays. Without it, a
  reader adds the missing thing back. Example: why an option has no
  default value.
- A warning against a change stays, even where the code seems to show
  it: an order that must hold, or a step that must not move.
- A figure that explains why a value is what it is stays, even when
  another place owns the figure: it is the why. A figure that only
  describes how things stand today goes.
- A comment sits directly above what it explains.
- A comment or doc says only what holds where it sits; how another place
  works is that place's to say, and it points there by role.
- A fact another place owns is not copied, unless the reader needs it
  here to see why. A pointer points at something that still exists.
- A sentence that only says what the code plainly shows goes.
- Comments merged into one keep each item's own reasons.
- A comment is as long as its why needs, and no longer. No
  code-restating docblocks.
- One sentence above an export may say what it is for, on one line: no
  parameter restated, no usage example.
