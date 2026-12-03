#!/bin/bash
# Runs the automated mission playthrough headless. Exit code 0 = all checks passed.
G=${GODOT:-godot}
cd "$(dirname "$0")/.."
$G --headless --path . -- --autotest
