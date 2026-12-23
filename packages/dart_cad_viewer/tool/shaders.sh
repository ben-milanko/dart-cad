#!/bin/sh
# Builds assets/scene.shaderbundle from shaders/, with the compiler that comes
# with Flutter. Run it after changing a shader, and after a new Flutter version
# if gpu_scene_test.dart says so.
#
#   tool/shaders.sh path/to/flutter [out]
set -e
cd "$(dirname "$0")/.."
out=${2:-assets/scene.shaderbundle}
compiler=$(ls "$1"/bin/cache/artifacts/engine/*/impellerc | head -n 1)
"$compiler" --sl="$out" --shader-bundle='{
  "FaceVertex": {"type": "vertex", "file": "shaders/face.vert"},
  "FaceFragment": {"type": "fragment", "file": "shaders/face.frag"},
  "LineVertex": {"type": "vertex", "file": "shaders/line.vert"},
  "LineFragment": {"type": "fragment", "file": "shaders/line.frag"}
}'
