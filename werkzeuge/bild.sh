#!/bin/bash
# Bild(er) aus dem laufenden Spiel ohne Grafikkarte: werkzeuge/bild.sh szene=start [bilder=6 abstand=0.15] [gr=1280x720]
cd "$(dirname "$0")/.."; export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/tmp/xdg}; mkdir -p "$XDG_RUNTIME_DIR"
export VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/opt/lavapipe/lvp_icd.json} # ohne das weicht Godot still auf den alten Renderer aus, dann stimmen die Farben nicht
fehler=$(godot --headless --path . --check-only --script res://werkzeuge/bild.gd 2>&1 | grep -A1 "Parse Error"); [ -n "$fehler" ] && { echo "$fehler"; exit 1; }
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver vulkan --audio-driver Dummy --fixed-fps ${FPS:-60} res://werkzeuge/bild.tscn -- --fenster "$@" 2>&1 | grep --line-buffered -E '^Bild|^Aufbau|^Aufgew|SHADER ERROR|SCRIPT ERROR|Parse Error|res:.*gd' | perl -ne '$|=1; print if $n{$_}++ < 2'
