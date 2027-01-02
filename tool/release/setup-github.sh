#!/bin/bash
# Keep all values out of shell expansion, traces and command lines.
set +x
set -eu
exec python3 "$(dirname "$0")/setup_github.py" "$@"
