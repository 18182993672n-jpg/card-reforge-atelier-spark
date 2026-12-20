#!/bin/zsh
set -eu
cd "$(dirname "$0")"
host="$PWD/first_session.gd"
cd ../../outputs/Spark
engine="${GODOT:-$PWD/../../local/Godot.app/Contents/MacOS/Godot}"
if [[ ! -x "$engine" ]]; then engine=godot; fi
exec "$engine" --script "$host" -- "$@"
