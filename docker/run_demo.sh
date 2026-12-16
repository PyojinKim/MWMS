#!/bin/bash
# OSRR replication demo: MWMS 3-DoF camera orientation tracking on the bundled
# ICL-NUIM "of kt0" sequence (first MWMS_FRAMES frames), headless GNU Octave.
set -eu
REPO=${MWMS_REPO:-/opt/MWMS}
DATA=${MWMS_DATA:-$REPO/ICL-NUIMdataset/of_kt0}
FRAMES=${MWMS_FRAMES:-100}
THRESH=${MWMS_RMD_THRESHOLD:-2.0}
OUT=${MWMS_OUT:-$(mktemp -d)}
echo "[demo] MWMS on $DATA, $FRAMES frames, output in $OUT"
octave-cli --no-gui -q \
    --path /opt/mwms_mex --path "$REPO/docker/octave_shims" --path "$REPO/docker/octave" \
    --eval "run_mwms_demo('$REPO/MWMS_core', '$DATA', $FRAMES, '$OUT', $THRESH)" 2>&1 \
    | grep --line-buffered -v -E "images are imported to workspace|^\s*$"
