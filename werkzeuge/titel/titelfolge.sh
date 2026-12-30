#!/bin/bash
# Bilder vom Titelbildschirm ohne Grafikkarte, Argumente siehe titelfolge.gd
cd "$(dirname "$0")/../.."; export XDG_RUNTIME_DIR=${XDG_RUNTIME_DIR:-/tmp/xdg}; mkdir -p "$XDG_RUNTIME_DIR"
export VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/opt/lavapipe/lvp_icd.json}
xvfb-run -a -s "-screen 0 2560x1440x24" godot --path . --rendering-driver vulkan --audio-driver Dummy ${FILM:+--write-movie $FILM} --fixed-fps ${FPS:-60} res://werkzeuge/titel/titelfolge.tscn -- --fenster "$@" 2>&1 | grep -E "ERROR|Error|res:.*gd|^Folge" | head -${ZEILEN:-20}
