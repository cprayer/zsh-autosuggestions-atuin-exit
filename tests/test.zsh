#!/usr/bin/env zsh

# Minimal tests for the plugin logic.
# Run: zsh ./tests/test.zsh

emulate -L zsh

setopt nounset

assert_eq() {
  local name=$1
  local got=$2
  local expected=$3

  if [[ "$got" != "$expected" ]]; then
    print -r -- "FAIL: $name"
    print -r -- "  expected: $expected"
    print -r -- "  got:      $got"
    return 1
  fi
}

# --- atuin stub -------------------------------------------------------

# Records are stored oldest -> newest.
# Format: "<directory>|<command>|<exit>"
typeset -ga ATUIN_DB
typeset -g ATUIN_FILTER_MODE=global

atuin() {
  emulate -L zsh

  # Note: `atuin search` is called inside command substitution, which runs in
  # a subshell. So we don't try to count calls via variables here.

  local sub=${1-}
  shift || true
  [[ "$sub" == search ]] || return 1

  local cwd=""
  local filter_mode=$ATUIN_FILTER_MODE
  local limit=1
  local format="{exit}"
  local query=""

  while (( $# )); do
    case "$1" in
      --cwd)
        cwd=$2
        shift 2
        ;;
      --filter-mode)
        filter_mode=$2
        shift 2
        ;;
      --limit)
        limit=$2
        shift 2
        ;;
      --format)
        format=$2
        shift 2
        ;;
      --)
        shift
        query=${1-}
        break
        ;;
      *)
        shift
        ;;
    esac
  done

  # Simulate Atuin's directory-scoped default filter behavior.
  # If filter mode is set to directory and no explicit --cwd is given,
  # only return results from the current $PWD.
  if [[ -z "$cwd" && "$filter_mode" == directory ]]; then
    cwd=$PWD
  fi

  local -a out
  local i=${#ATUIN_DB}
  while (( i > 0 )); do
    local rec=$ATUIN_DB[$i]
    local rec_dir=${rec%%|*}
    local rest=${rec#*|}
    local rec_cmd=${rest%%|*}
    local rec_exit=${rest#*|}

    if [[ -n "$cwd" && "$rec_dir" != "$cwd" ]]; then
      (( i-- ))
      continue
    fi

    if [[ "$rec_cmd" == "$query"* ]]; then
      if [[ "$format" == '{exit}' ]]; then
        out+=("$rec_exit")
      else
        out+=("$rec_cmd"$'\t'"$rec_exit")
      fi
      (( ${#out} >= limit )) && break
    fi

    (( i-- ))
  done

  print -r -- ${(F)out}
}

# --- load plugin ------------------------------------------------------

ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE='fg=8'

source ./zsh-autosuggestions-atuin-exit.plugin.zsh

reset_plugin_cache() {
  _atuin_autosuggest_status__precmd
}

# --- tests ------------------------------------------------------------

ATUIN_DB=(
  "/a|cd Documents/practice|0"
  "/b|cd Documents/practice|1"
  "/a|echo hi|1"
  "/a|echo hi|0"
)

reset_plugin_cache

# 1) If command exists in current dir, use that status.
unset ZSH_ATUIN_AUTOSUGGEST_FORCE_GLOBAL_FILTER
PWD=/b
_atuin_autosuggest_status__style_for_suggestion 'cd Documents/practice'
assert_eq "cwd match -> failure" "$_ATUIN_AUTOSUGGEST_NEXT_STYLE" "$_ATUIN_AUTOSUGGEST_FAILURE_STYLE" || exit 1

# 2) If command does not exist in current dir, fall back to global (latest run).
reset_plugin_cache
ATUIN_FILTER_MODE=global
unset ZSH_ATUIN_AUTOSUGGEST_FORCE_GLOBAL_FILTER
PWD=/c
_atuin_autosuggest_status__style_for_suggestion 'cd Documents/practice'
assert_eq "no cwd match -> global failure" "$_ATUIN_AUTOSUGGEST_NEXT_STYLE" "$_ATUIN_AUTOSUGGEST_FAILURE_STYLE" || exit 1

# 2b) Default off: if Atuin default filter mode is directory, global fallback may not work.
reset_plugin_cache
ATUIN_FILTER_MODE=directory
unset ZSH_ATUIN_AUTOSUGGEST_FORCE_GLOBAL_FILTER
PWD=/c
_atuin_autosuggest_status__style_for_suggestion 'cd Documents/practice'
assert_eq "dir filter default (flag off) -> default style" "$_ATUIN_AUTOSUGGEST_NEXT_STYLE" "$ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE" || exit 1

# 2c) Flag on: force global filter mode so fallback works even under directory default.
reset_plugin_cache
ATUIN_FILTER_MODE=directory
ZSH_ATUIN_AUTOSUGGEST_FORCE_GLOBAL_FILTER=1
PWD=/c
_atuin_autosuggest_status__style_for_suggestion 'cd Documents/practice'
assert_eq "dir filter default (flag on) -> global failure" "$_ATUIN_AUTOSUGGEST_NEXT_STYLE" "$_ATUIN_AUTOSUGGEST_FAILURE_STYLE" || exit 1

# 3) Caching: second call should reuse the cached result.
reset_plugin_cache
PWD=/a
_atuin_autosuggest_status__style_for_suggestion 'echo hi'
assert_eq "cache step1 -> success" "$_ATUIN_AUTOSUGGEST_NEXT_STYLE" "$_ATUIN_AUTOSUGGEST_SUCCESS_STYLE" || exit 1

# Change `atuin` behavior, but keep the same prompt cache.
atuin() {
  emulate -L zsh
  local sub=${1-}
  shift || true
  [[ "$sub" == search ]] || return 1
  print -r -- "echo hi"$'\t'"1"
}

_atuin_autosuggest_status__style_for_suggestion 'echo hi'
assert_eq "cache step2 -> still success" "$_ATUIN_AUTOSUGGEST_NEXT_STYLE" "$_ATUIN_AUTOSUGGEST_SUCCESS_STYLE" || exit 1

print -r -- "OK"
