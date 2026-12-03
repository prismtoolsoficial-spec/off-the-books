#!/bin/bash
# Loads the whole project headless (autoloads included) and reports script errors.
G=${GODOT:-/opt/godot/Godot_v4.4.1-stable_linux.x86_64}
cd "$(dirname "$0")/.."
out=$(timeout 300 $G --headless --path . --import 2>&1 | grep -E -A1 "SCRIPT ERROR|Parse Error")
if [ -n "$out" ]; then echo "$out"; exit 1; fi
echo "ALL SCRIPTS OK"
