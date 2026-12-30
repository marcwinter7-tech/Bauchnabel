#!/bin/bash
# Bilder der Knopftafel ohne Grafikkarte: werkzeuge/tafelbild.sh lage=anfang,mitte,spaet [gr=1920x1080] [aus=/tmp/bilder]
cd "$(dirname "$0")/.."; export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/tmp/xdg}; mkdir -p "$XDG_RUNTIME_DIR"
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver vulkan --audio-driver Dummy res://werkzeuge/tafelbild.tscn -- --fenster "$@" 2>&1 | grep -E '^Bild|ERROR|res:.*gd'
