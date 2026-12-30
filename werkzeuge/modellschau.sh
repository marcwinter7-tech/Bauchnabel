#!/bin/bash
# Modelle einzeln ansehen, ohne das Spiel: werkzeuge/modellschau.sh was=wecker kam=0,2,6 ziel=0,1,0 name=wecker
cd "$(dirname "$0")/.."; export VK_ICD_FILENAMES=${VK_ICD_FILENAMES:-/opt/lavapipe/lvp_icd.json}
xvfb-run -a -s "-screen 0 1920x1080x24" godot --path . --rendering-driver vulkan --audio-driver Dummy --resolution ${GR:-1280x720} res://werkzeuge/modellschau.tscn -- "$@" 2>&1 | grep -E '^Bild|SCRIPT ERROR|Parse Error|SHADER ERROR|^ERROR|modellschau.gd'
