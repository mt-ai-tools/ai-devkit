---
enforce: [before-thinking, before-acting, before-finishing]
work: [shape, write]
summary: A write that depends on stored data changes anything only where that data is still as it was when read; a write that depends on none needs no guard.
---

# Guard what a write read

- A write depends on stored data where its values, or whether it
  happens, come from that data. Such a write changes anything only
  where that data is still as it was when it was read.
- The builder picks the guard and names it in a comment at the write.
  The common ones: one statement that checks and changes; a lock held
  from the read until the transaction ends; a change number that the
  write compares and raises.
- A write that depends on no stored data needs no guard. Of two such
  writes, the last to arrive stands.
- A check whether the person may act makes a write depend on stored
  data only where the write changes what that check reads.
- A write that finds the data changed writes nothing, and answers that
  the data changed.
- Where the builder cannot tell, the write depends on stored data.
