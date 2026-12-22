#!/bin/bash
# Renders the art again after a change to the floor plan, the cast, or the models. Takes about half an hour.
# Needs Python 3.13 with Blender and Pillow: pip install bpy pillow
set -euo pipefail
cd "$(dirname "$0")/../.."
mkdir -p .build
swift run blobhaus-frames plan > .build/plan.json
python3 Tools/art/bake.py .build/plan.json Resources/Art "$@"
