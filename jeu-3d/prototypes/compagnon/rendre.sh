#!/usr/bin/env bash
# Rendu des aperçus du compagnon : ./prototypes/compagnon/rendre.sh [vues=…]
# Par défaut le rendu Mobile de l'iPad (Vulkan logiciel lavapipe) ; RENDU=gl_compatibility sinon.
set -euo pipefail
cd "$(dirname "$0")/../.."
G=.outils/Godot_v4.7.2-stable_linux.x86_64
[ -f /opt/lavapipe/lvp_icd.json ] && export VK_ICD_FILENAMES=/opt/lavapipe/lvp_icd.json
timeout 600 xvfb-run -a -s "-screen 0 1280x900x24" "$G" --path . --rendering-method "${RENDU:-mobile}" \
	--resolution 1180x820 --audio-driver Dummy --fixed-fps 30 -s res://prototypes/compagnon/apercu.gd -- "$@" 2>&1 \
	| grep -E "ERROR|SCRIPT|Capture|ÉCHEC|at: |Vulkan|OpenGL" | head -40
