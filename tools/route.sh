#!/bin/bash
# Run after importing game. Only this fresh copy gets a unique user:// folder.
set -eu
cd "$(dirname "$0")/.."
dir=$(mktemp -d "${TMPDIR:-/tmp}/ForgeRoute-XXXXXX")
echo "$dir"
mkdir "$dir/cap" "$dir/restart"
cp -R game "$dir/game"
sed -i.bak "s/config\/name=\"FarmForge\"/config\/name=\"$(basename "$dir")\"/" "$dir/game/project.godot"
export ROUTE_DIR="$dir/cap"
"${FARMFORGE_GODOT:-godot}" --resolution "${SIZE:-1280x720}" --path "$dir/game" --script res://tests/route.gd > "$dir/log" 2>&1
ROUTE_DIR="$dir/restart" RESTORE=yes "${FARMFORGE_GODOT:-godot}" --resolution "${SIZE:-1280x720}" --path "$dir/game" --script res://tests/route.gd >> "$dir/log" 2>&1
cat "$dir/log"
