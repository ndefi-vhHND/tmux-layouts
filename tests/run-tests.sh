#!/usr/bin/env bash
# Runs bin/tmux-up in dry-run mode and checks what it plans to do.
set -uo pipefail

SCRIPT_DIR=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
REPO_DIR=$(CDPATH= cd -- "$SCRIPT_DIR/.." && pwd)
UP="$REPO_DIR/bin/tmux-up"
TMP_DIR=$(mktemp -d)
trap 'rm -rf "$TMP_DIR"' EXIT

passed=0
failed=0

ok() {
  passed=$((passed + 1))
  printf 'ok   %s\n' "$1"
}

not_ok() {
  failed=$((failed + 1))
  printf 'fail %s\n' "$1"
}

expect_contains() {
  local label=$1 needle=$2 haystack=$3
  case "$haystack" in
    *"$needle"*) ok "$label" ;;
    *)
      not_ok "$label"
      printf '  wanted: %s\n' "$needle"
      ;;
  esac
}

expect_status() {
  local label=$1 wanted=$2 actual=$3
  if [ "$wanted" -eq "$actual" ]; then
    ok "$label"
  else
    not_ok "$label"
    printf '  wanted %s got %s\n' "$wanted" "$actual"
  fi
}

out=$("$UP" --list)
expect_contains "list shows dev" "dev" "$out"
expect_contains "list shows ssh-ops" "ssh-ops" "$out"

out=$("$UP" --layout dev --dry-run)
lines=$(printf '%s\n' "$out" | wc -l)
expect_contains "dev session is created" "tmux new-session -d -s dev -n edit" "$out"
expect_contains "dev runs the test command" "npm test -- --watch" "$out"
expect_status "dev plans four windows" 4 "$lines"

out=$("$UP" --layout ssh-ops --dry-run)
expect_contains "ssh-ops opens the config" "nvim ~/.ssh/config" "$out"
expect_contains "ssh-ops expands home" "$HOME/.ssh" "$out"

"$UP" --layout missing >/dev/null 2>&1
expect_status "missing layout exits 2" 2 "$?"

"$UP" --bogus >/dev/null 2>&1
expect_status "unknown flag exits 2" 2 "$?"

"$UP" --layout >/dev/null 2>&1
expect_status "flag without value exits 2" 2 "$?"

out=$("$UP" --layout "$REPO_DIR/layouts/dev.json" --session "my work" --dry-run)
expect_contains "path layout is accepted" "tmux new-session" "$out"
expect_contains "session name is sanitized" "-s my-work" "$out"

printf '{"name": "broken", "windows": []}\n' > "$TMP_DIR/broken.json"
"$UP" --layout "$TMP_DIR/broken.json" >/dev/null 2>&1
expect_status "empty window list exits 2" 2 "$?"

out=$("$UP" --layout dev --attach --dry-run)
expect_contains "attach adds a final command" "tmux attach -t dev" "$out"

printf '\n%d passed, %d failed\n' "$passed" "$failed"
[ "$failed" -eq 0 ]
