#!/bin/sh
set -eu
cd "$(dirname "$0")/../../.."
mkdir -p dist/six-farm-graybox-input
python3 -B tools/build/six-farm-graybox/grade.py
python3 -B tools/build/six-farm-graybox/forest.py
lune run tools/build/six-farm-graybox/model.luau
rojo build six-farm-graybox.project.json -o dist/six-farm-graybox.rbxl
