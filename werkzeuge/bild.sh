#!/bin/bash
# Bild(er) aus dem laufenden Spiel ohne Grafikkarte: werkzeuge/bild.sh szene=start [bilder=6 abstand=0.15] [gr=1280x720]
cd "$(dirname "$0")/.."; export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/tmp/xdg}; mkdir -p "$XDG_RUNTIME_DIR"
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver vulkan --audio-driver Dummy res://werkzeuge/bild.tscn -- --fenster "$@" 2>&1 | grep -E '^Bild|SCRIPT ERROR|Parse Error|res:.*gd:'
