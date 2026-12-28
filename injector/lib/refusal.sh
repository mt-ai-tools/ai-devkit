#!/usr/bin/env bash
# The words the hook hands the operator when it refuses a turn — in one place,
# so the suite asserts the wiring rather than the wording. Sourced, never
# executed.

# Why a turn was refused: the rules directory holds no rule files.
no_rules_note() {
  printf 'No rule files at: %s\n' "$1"
}

# Why a turn was refused: the shapes directory holds no shape files.
no_shapes_note() {
  printf 'No shape files at: %s\n' "$1"
}

# What a refusal means for the operator, whatever caused it.
turn_refused_note() {
  printf 'Injector hook failed: the rules and shapes were not put in front of the agent. Nothing runs until this is fixed.\n'
}

# Why a turn was refused: the kit's workflow folder is not where the kit keeps it.
no_workflow_note() {
  printf 'No workflow folder at: %s\n' "$1"
}

# Why a turn was refused: a workflow file has no description to index it by.
workflow_file_undescribed_note() {
  printf 'Workflow file with no description in its header: %s\n' "$1"
}
