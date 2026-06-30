# tmux-layouts

Launcher for versioned tmux layouts. A layout is a JSON file with a name, an
optional start directory and a list of windows, so the same session shape works
on every machine you log in to.

Start a session from a layout:

    bin/tmux-up --layout dev --session work

`bin/tmux-up --list` prints the layouts in `layouts/`. Add `--dry-run` to see
the tmux commands before anything runs, and `--attach` to jump into the new
session.

Tests run with `bash tests/run-tests.sh`.
