#!/usr/bin/env bash
# The kit's settings, in one place: the config file's name, each setting's
# default and what it names, and the reader that resolves each key to a path
# or a word. Sourced, never executed.
#
# The file is read every turn by every session, so it is read line by line as
# `KEY=value` and never sourced or run: anyone able to edit it would otherwise
# run any command on every turn. Whatever falls outside that grammar is refused
# with a message rather than guessed at, since a guess is how a typo or a
# planted line slips through.

. "$(dirname "${BASH_SOURCE[0]}")/copy-record.sh"

# The file a project keeps at its root. Absent, every key is its default.
CONFIG_FILE_NAME="aidk-config.env"

# The one token a value may hold: where the kit itself is mounted, found from
# this file's own location. A `{root}` token was dropped on purpose: it only
# repeated what a plain path already means.
CONFIG_KIT_TOKEN="{ai-devkit}"

# What a setting names. A kept setting names material the project keeps for
# the kit; a command names a file the kit runs; a pool names a folder where
# the kit makes folders of its own. A word is no path: it is one of a fixed
# few words.
CONFIG_KIND_KEPT="kept"
CONFIG_KIND_COMMAND="command"
CONFIG_KIND_POOL="pool"
CONFIG_KIND_WORD="word"

# Every key the kit reads, in the order the example lists them, as "<KEY>
# <kind> <default>"; a word setting then lists the other words it may be.
# This is the defaults' one home; the shipped example repeats them for the
# operator to copy, and a test keeps the two equal.
CONFIG_SETTINGS=(
  "AIDK_RULES $CONFIG_KIND_KEPT {ai-devkit}/presets/rules"
  "AIDK_SHAPES $CONFIG_KIND_KEPT {ai-devkit}/presets/shapes"
  "AIDK_CONVENTIONS $CONFIG_KIND_KEPT aidk-conventions"
  "AIDK_PLANS $CONFIG_KIND_KEPT aidk-plans"
  "AIDK_REVIEW $CONFIG_KIND_KEPT aidk-review"
  "AIDK_ORGANIZER $CONFIG_KIND_KEPT aidk-organizer"
  "AIDK_CLEAN_COPY $CONFIG_KIND_COMMAND aidk-clean-copy"
  "AIDK_VERSION_CONTROL_COPIES $CONFIG_KIND_POOL ../aidk-copies"
  "AIDK_VERSION_CONTROL_AFTER_COPY $CONFIG_KIND_COMMAND aidk-after-copy"
  "AIDK_VERSION_CONTROL_SUB_REPOSITORIES $CONFIG_KIND_WORD pinned default-branch"
)

# The separator between the parts of a row this reader hands back: the ASCII
# unit separator, which no line of the file can hold unnoticed and which bash
# never collapses the way it collapses a run of tabs.
CONFIG_US=$'\037'

# --- The words a refusal hands the operator — in one place, so the suite
# asserts the wiring rather than the wording. Each names the line, and the key
# or path, so the operator never has to guess which line was meant.

config_not_a_setting_note() {
  printf '%s, line %s: not a KEY=value setting.\n' "$CONFIG_FILE_NAME" "$1"
}

config_bad_key_note() {
  printf '%s, line %s: the key "%s" is not upper-case letters, digits and underscores.\n' "$CONFIG_FILE_NAME" "$1" "$2"
}

config_empty_value_note() {
  printf '%s, line %s: %s has no value.\n' "$CONFIG_FILE_NAME" "$1" "$2"
}

config_padded_value_note() {
  printf '%s, line %s: the value of %s starts or ends with white space.\n' "$CONFIG_FILE_NAME" "$1" "$2"
}

config_shell_value_note() {
  printf '%s, line %s: the value of %s holds a quote, a dollar sign, a backtick or a backslash; the file is never run by a shell, so none of them would do what a shell does with it.\n' "$CONFIG_FILE_NAME" "$1" "$2"
}

config_unknown_key_note() {
  printf '%s, line %s: %s is not a key the kit reads.\n' "$CONFIG_FILE_NAME" "$1" "$2"
}

config_unknown_token_note() {
  printf '%s, line %s: %s holds %s; the only token is %s.\n' "$CONFIG_FILE_NAME" "$1" "$2" "$3" "$CONFIG_KIT_TOKEN"
}

config_key_twice_note() {
  printf '%s, line %s: %s is set again; line %s set it already.\n' "$CONFIG_FILE_NAME" "$1" "$2" "$3"
}

config_bad_word_note() {
  printf '%s, line %s: %s is set to "%s"; it takes only one of: %s.\n' "$CONFIG_FILE_NAME" "$1" "$2" "$3" "$4"
}

config_path_missing_note() {
  printf '%s, line %s: %s is set to %s, which does not exist.\n' "$CONFIG_FILE_NAME" "$1" "$2" "$3"
}

config_unreadable_note() {
  printf '%s cannot be read as a file.\n' "$1"
}

config_copy_record_unreadable_note() {
  printf '%s lies beside the copy the kit runs in, and cannot be read as a copy'\''s record.\n' "$1"
}

config_copy_project_missing_note() {
  printf '%s names %s as the project the copy was made from, and no folder stands there.\n' "$1" "$2"
}

config_unasked_key_note() {
  printf 'The kit reads no configuration key named %s.\n' "$1"
}

config_word_not_path_note() {
  printf '%s takes a word, not a path.\n' "$1"
}

config_path_not_word_note() {
  printf '%s takes a path, not a word.\n' "$1"
}

# --- Transforms: values in, values out.

# The row of the settings table for a key, or a non-zero status where the kit
# reads no such key.
config_row_for() {
  local row
  for row in "${CONFIG_SETTINGS[@]}"; do
    [ "${row%% *}" = "$1" ] || continue
    printf '%s\n' "$row"
    return 0
  done
  return 1
}

# True if the key is one the kit reads. Read off the settings table, so a key
# gains its place in the file the moment it gains a default, and never
# otherwise.
is_config_key() {
  config_row_for "$1" >/dev/null
}

# What a key's setting names: one of the CONFIG_KIND_ words.
config_kind_of() {
  local row key kind rest
  row="$(config_row_for "$1")" || return 1
  read -r key kind rest <<<"$row"
  printf '%s\n' "$kind"
}

# A key's default. A word setting's default is the first of its words.
config_default_of() {
  local row key kind rest
  row="$(config_row_for "$1")" || return 1
  read -r key kind rest <<<"$row"
  [ "$kind" = "$CONFIG_KIND_WORD" ] && rest="${rest%% *}"
  printf '%s\n' "$rest"
}

# The words a word setting takes, its default first, one per line; nothing
# for a setting that names a path.
config_words_of() {
  local row key kind rest words
  row="$(config_row_for "$1")" || return 1
  read -r key kind rest <<<"$row"
  [ "$kind" = "$CONFIG_KIND_WORD" ] || return 0
  read -ra words <<<"$rest"
  printf '%s\n' "${words[@]}"
}

# True if the value is one of the words a word setting takes.
is_config_word() {
  local words word
  words="$(config_words_of "$1")" || return 1
  while IFS= read -r word; do
    [ "$word" = "$2" ] && return 0
  done <<<"$words"
  return 1
}

# Every key with its default, as "<KEY>=<default>" in the table's order: the
# lines the shipped example holds, each behind a `#`.
list_config_defaults() {
  local row key default
  for row in "${CONFIG_SETTINGS[@]}"; do
    key="${row%% *}"
    default="$(config_default_of "$key")"
    printf '%s=%s\n' "$key" "$default"
  done
}

# One line of the file, given its number: nothing for a blank line or a
# comment, "<KEY><CONFIG_US><value>" for a setting, and a refusal on stderr with
# a non-zero status for anything else. Only a line starting with `#` is a
# comment; a `#` later in a line is part of the value, and a path that does not
# exist is refused further on.
parse_config_line() {
  local number="$1" line="$2" key value
  [ -z "$line" ] && return 0
  [ "${line:0:1}" = "#" ] && return 0
  case "$line" in
    *=*) ;;
    *) config_not_a_setting_note "$number" >&2; return 1 ;;
  esac
  key="${line%%=*}"
  value="${line#*=}"
  [ -n "$key" ] || { config_not_a_setting_note "$number" >&2; return 1; }
  # `export KEY`, `KEY ` and lower-case keys all land here: the grammar has no
  # room for a shell's spelling of a setting, so none is half-understood.
  [[ "$key" =~ ^[A-Z][A-Z0-9_]*$ ]] || { config_bad_key_note "$number" "$key" >&2; return 1; }
  is_config_key "$key" || { config_unknown_key_note "$number" "$key" >&2; return 1; }
  [ -n "$value" ] || { config_empty_value_note "$number" "$key" >&2; return 1; }
  # White space at either end is invisible in an editor, and a stray carriage
  # return from another platform's line endings is one of them.
  [[ "$value" =~ ^[[:space:]]|[[:space:]]$ ]] && { config_padded_value_note "$number" "$key" >&2; return 1; }
  # Quotes, `$`, backticks and backslashes are what a shell would act on. The
  # file is never run, so a value holding one cannot mean what its writer
  # likely meant by it; refusing says so instead of taking it literally.
  case "$value" in
    *\"* | *\'* | *\`* | *\$* | *\\*)
      config_shell_value_note "$number" "$key" >&2; return 1 ;;
  esac
  local kind words
  kind="$(config_kind_of "$key")"
  if [ "$kind" = "$CONFIG_KIND_WORD" ] && ! is_config_word "$key" "$value"; then
    words="$(config_words_of "$key")"
    config_bad_word_note "$number" "$key" "$value" "${words//$'\n'/, }" >&2
    return 1
  fi
  local rest="${value//"$CONFIG_KIT_TOKEN"/}" part
  case "$rest" in
    *[{}]*)
      part="$(config_brace_part "$rest")"
      config_unknown_token_note "$number" "$key" "$part" >&2; return 1 ;;
  esac
  printf '%s%s%s\n' "$key" "$CONFIG_US" "$value"
}

# The brace-bearing part of a value, for naming it in a refusal: the first
# `{…}` it holds, or the value itself where a brace stands unpaired.
config_brace_part() {
  if [[ "$1" =~ \{[^{}]*\} ]]; then printf '%s' "${BASH_REMATCH[0]}"; else printf '%s' "$1"; fi
}

# The file's text, on stdin, as its settings: one "<line><CONFIG_US><KEY><CONFIG_US><value>"
# per setting, in the order written. Any line refused refuses the whole text,
# and so does a key set twice — which of the two was meant would be a guess.
parse_config_settings() {
  local number=0 line setting settings="" first
  while IFS= read -r line || [ -n "$line" ]; do
    number=$((number + 1))
    setting="$(parse_config_line "$number" "$line")" || return 1
    [ -n "$setting" ] || continue
    first="$(config_setting_for "${setting%%"$CONFIG_US"*}" "$settings")"
    if [ -n "$first" ]; then
      config_key_twice_note "$number" "${setting%%"$CONFIG_US"*}" "${first%%"$CONFIG_US"*}" >&2
      return 1
    fi
    settings+="$number$CONFIG_US$setting"$'\n'
  done
  printf '%s' "$settings"
}

# The setting for one key among parsed settings, as "<line><CONFIG_US><value>",
# or nothing where the key is not set.
config_setting_for() {
  local key="$1" settings="$2" row number rest
  while IFS= read -r row; do
    [ -n "$row" ] || continue
    number="${row%%"$CONFIG_US"*}"
    rest="${row#*"$CONFIG_US"}"
    [ "${rest%%"$CONFIG_US"*}" = "$key" ] || continue
    printf '%s%s%s\n' "$number" "$CONFIG_US" "${rest#*"$CONFIG_US"}"
    return 0
  done <<<"$settings"
}

# A value as an absolute path: the kit token becomes the kit's own location,
# as a plain string, and then a path beginning with `/` is taken as written
# while any other is read from the project root, as every common config reads
# its paths.
resolve_config_value() {
  local value="$1" kit="$2" root="$3"
  value="${value//"$CONFIG_KIT_TOKEN"/$kit}"
  case "$value" in
    /*) printf '%s\n' "$value" ;;
    *) printf '%s/%s\n' "$root" "$value" ;;
  esac
}

# --- Reads: they look at the world and change nothing.

# The kit's own root, absolute, found from where this file sits, because every
# line naming it is read by someone not standing where this ran.
get_kit_dir() {
  (cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)
}

# The project the kit is run for. Where the kit lies in a copy of the project,
# it is the project the copy's record names, as a copy holds no config file of
# its own; a record that cannot be read, or names no folder, is refused rather
# than read as no copy, which would hand out the defaults unseen. Elsewhere it
# is the project Claude Code names, and on a machine with no such variable set
# the working directory stands in.
get_project_root() {
  local kit copy record text project
  kit="$(get_kit_dir)"
  kit="$(cd "$kit" && pwd -P)" || return 1
  copy="$(find_copy_around "$kit")"
  if [ -z "$copy" ]; then
    printf '%s\n' "${CLAUDE_PROJECT_DIR:-$PWD}"
    return 0
  fi
  record="$(copy_record_path "$copy")"
  text="$(read_copy_record "$copy")" || { config_copy_record_unreadable_note "$record" >&2; return 1; }
  project="$(copy_record_project "$text")"
  [ -d "$project" ] || { config_copy_project_missing_note "$record" "$project" >&2; return 1; }
  printf '%s\n' "$project"
}

# The settings in the file at the given path, parsed; nothing where there is no
# file. Something at that path that cannot be read as a file is refused rather
# than taken for no file: it was meant to say something, and nobody can tell
# what.
find_config_settings() {
  local file="$1"
  [ -e "$file" ] || return 0
  [ -f "$file" ] && [ -r "$file" ] || { config_unreadable_note "$file" >&2; return 1; }
  parse_config_settings <"$file"
}

# Every key the kit reads, as "<KEY><CONFIG_US><kind><CONFIG_US><value>", in
# the settings table's order: the value is an absolute path, or for a word
# setting the word. The whole file is judged on every call, so no caller acts
# on a file another caller would refuse.
#
# A path set in the file must exist: a typo must not pass. A default whose
# path is missing is handed back all the same, and staying silent about it is
# the caller's — no key is special here, so whether one is required is decided
# by whoever looks it up. Since a missing set path never gets this far, a path
# that does not exist is always a default. The rows are handed back only once
# every key has passed, so a refusal never leaves a caller holding half a list.
list_config_values() {
  local root kit settings row key kind found number value rows=""
  root="$(get_project_root)" || return 1
  kit="$(get_kit_dir)"
  settings="$(find_config_settings "$root/$CONFIG_FILE_NAME")" || return 1
  for row in "${CONFIG_SETTINGS[@]}"; do
    key="${row%% *}"
    kind="$(config_kind_of "$key")"
    found="$(config_setting_for "$key" "$settings")"
    if [ -n "$found" ]; then
      number="${found%%"$CONFIG_US"*}"
      value="${found#*"$CONFIG_US"}"
    else
      number=""
      value="$(config_default_of "$key")"
    fi
    if [ "$kind" != "$CONFIG_KIND_WORD" ]; then
      value="$(resolve_config_value "$value" "$kit" "$root")"
      if [ -n "$number" ] && [ ! -e "$value" ]; then
        config_path_missing_note "$number" "$key" "$value" >&2
        return 1
      fi
    fi
    rows+="$key$CONFIG_US$kind$CONFIG_US$value"$'\n'
  done
  printf '%s' "$rows"
}

# The value for one key the kit reads, path or word alike. Refused where the
# file is refused, whichever key it is wrong about. It hands back nothing for
# a key the kit does not read, so its caller refuses that key first.
find_config_value() {
  local key="$1" values row kind_and_value
  values="$(list_config_values)" || return 1
  while IFS= read -r row; do
    [ "${row%%"$CONFIG_US"*}" = "$key" ] || continue
    kind_and_value="${row#*"$CONFIG_US"}"
    printf '%s\n' "${kind_and_value#*"$CONFIG_US"}"
    return 0
  done <<<"$values"
}

# The absolute path for one key that names a path. A word key is refused, so a
# caller never takes a word for a path.
get_config_path() {
  local key="$1" kind
  kind="$(config_kind_of "$key")" || { config_unasked_key_note "$key" >&2; return 1; }
  [ "$kind" != "$CONFIG_KIND_WORD" ] || { config_word_not_path_note "$key" >&2; return 1; }
  find_config_value "$key"
}

# The word for one key that takes a word. A path key is refused, so a caller
# never takes a path for a word.
get_config_word() {
  local key="$1" kind
  kind="$(config_kind_of "$key")" || { config_unasked_key_note "$key" >&2; return 1; }
  [ "$kind" = "$CONFIG_KIND_WORD" ] || { config_path_not_word_note "$key" >&2; return 1; }
  find_config_value "$key"
}
