---
description: Building a brief one step at a time, each step with a fresh builder.
---

# Build

## Taking a brief
When: the operator says go on a brief.
Do:
- The session takes the brief with the organizer's take command, so
  no other session starts it.

## A brief waits on another
When: the operator says go on a brief that waits on another.
Do:
- The session reads, in the brief waited on, only the steps the
  waiting brief names, and judges them in the code against what the
  waiting brief needs from them.
- Met: the session writes its verdict and what it read beside the
  wait's reason in the waiting brief, lifts the wait, and takes it.
- Not met: the session tells the operator what is missing; the wait
  stays.
Don't:
- A wait that names no step is not judged; the session asks the
  operator.

## Building a step
When: the brief has a step not yet built.
Do, in this order:
1. The session starts a fresh builder with everything the builder's
   own file asks for.
2. The builder builds the step and proves it as the step says.
3. The session reads the builder's changes against the step.
4. The session commits exactly the files that the builder's report
   names, and marks the step built in the brief, as the brief-writer's
   file says. A changed file that the report does not name belongs to
   somebody else.
5. The session shows the operator each Told or Advisor decision made
   in the step, laid out as decisions.md says.
6. Whenever the session names a step to the operator, it gives the
   brief's step count too: "Step 8 of 17".
Don't:
- A builder doesn't commit.
- The session doesn't send a builder more work after it reports:
  answers, fixes and the next step each go to a fresh builder.

## A builder grows long
When: the kit's size hook tells a builder it has grown long.
Do:
- The builder stops and reports as its own file says.
- A fresh builder carries on with what is left.
Don't:
- Where the builder stopped before changing anything, no fresh
  builder is started: it would start as large and stop the same way.
  The session shrinks the brief as the brief-writer's file says, or
  splits the step, and only then starts one.

## A red no step explains
When: a builder reports a red its step does not explain.
Do:
- Once the step is committed and pushed, the session takes a clean
  copy of the pushed work with version-control's clean copy command,
  runs that suite in it, and gives the copy back.
- Green there: someone else's unfinished work caused it; the session
  says so to the operator.
- Red there: the session runs it once more in the copy as it stood
  before the step. Green before: the step broke it, and a fresh
  builder fixes it. Red before too: it is not the step's; the session
  says so to the operator.

## Building steps side by side
When: two or more steps need nothing from each other, change
  different files, and sit in modules that no test run rebuilds
  together.
Do:
- Where the steps need dependencies the operator approved, the
  session adds them first, one at a time, then starts the builders.
  Two installs at once overwrite each other's lock file.
- The session starts one builder for each, and reads and commits
  each on its own.

## The approach changes
When: the operator changes an approach, and work on the old approach
  exists in a brief or in the session.
Do, in this order:
1. The session stops the build.
2. The session lists the pieces of the old approach. It marks each
   piece keep or rebuild, with one line of reason.
3. The session shows the list as Told decisions, as decisions.md says.
   decisions.md gives some pieces to the operator. The session asks
   the operator about those pieces.
4. After the answers, the session writes the rebuild as steps. These
   steps include rebuilds of built steps. Then the build continues.
Don't:
- Don't build the new approach before the session shows the list.

## A builder stops
When: a builder meets a choice or a gap the step does not answer.
Do:
- The session sorts it as s1-intake.md says.
- The session writes the answer into the brief, as the brief-writer's
  file says a decision is written.
- A fresh builder carries on.

