#!/usr/bin/env bash
# shellcheck shell=bash
# Layout loading helpers shared by bin/tmux-up and the test harness.

tmuxup_die() {
  printf 'tmux-up: %s\n' "$1" >&2
  exit "${2:-1}"
}

tmuxup_need_file() {
  [ -f "$1" ] || tmuxup_die "layout file not found: $1" 2
}

# Turns a layout file into shell assignments on stdout so the caller can
# eval them. Every value goes through shlex.quote first.
TMUXUP_PARSER='
import json
import shlex
import sys

path = sys.argv[1]
try:
    with open(path, encoding="utf-8") as handle:
        data = json.load(handle)
except OSError as exc:
    sys.stderr.write("cannot open layout: %s\n" % exc)
    sys.exit(2)
except ValueError as exc:
    sys.stderr.write("layout is not valid json: %s\n" % exc)
    sys.exit(2)

if not isinstance(data, dict):
    sys.stderr.write("layout must be a json object\n")
    sys.exit(2)

windows = data.get("windows")
if not isinstance(windows, list) or not windows:
    sys.stderr.write("layout needs at least one window\n")
    sys.exit(2)

lines = [
    "LAYOUT_NAME=%s" % shlex.quote(str(data.get("name", ""))),
    "LAYOUT_ROOT=%s" % shlex.quote(str(data.get("root", ""))),
    "WINDOW_COUNT=%d" % len(windows),
]
for index, window in enumerate(windows):
    if not isinstance(window, dict):
        sys.stderr.write("window %d is not an object\n" % index)
        sys.exit(2)
    lines.append("WINDOW_%d_NAME=%s" % (index, shlex.quote(str(window.get("name", "")))))
    lines.append("WINDOW_%d_CMD=%s" % (index, shlex.quote(str(window.get("cmd", "")))))
print("\n".join(lines))
'

load_layout() {
  local file=$1 payload index var_name var_cmd
  tmuxup_need_file "$file"
  payload=$(python3 -c "$TMUXUP_PARSER" "$file") || tmuxup_die "could not parse $file" 2
  eval "$payload"
  WINDOW_NAMES=()
  WINDOW_CMDS=()
  index=0
  while [ "$index" -lt "$WINDOW_COUNT" ]; do
    var_name="WINDOW_${index}_NAME"
    var_cmd="WINDOW_${index}_CMD"
    WINDOW_NAMES+=("${!var_name}")
    WINDOW_CMDS+=("${!var_cmd}")
    unset "$var_name" "$var_cmd"
    index=$((index + 1))
  done
  unset WINDOW_COUNT
}
