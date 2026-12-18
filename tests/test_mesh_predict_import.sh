#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
PYTHON_COMPAT_DIR="${TMPDIR:-/tmp}/flyco_python_compat"

mkdir -p "$PYTHON_COMPAT_DIR"
ln -sf /usr/lib/python3/dist-packages/PyKDL.cpython-38-x86_64-linux-gnu.so "$PYTHON_COMPAT_DIR/"
ln -sf /usr/lib/python3/dist-packages/sip.cpython-38-x86_64-linux-gnu.so "$PYTHON_COMPAT_DIR/"

zsh -lc "
  source /opt/ros/noetic/setup.zsh &&
  source /home/sjh/anaconda3/etc/profile.d/conda.sh &&
  conda activate flyco &&
  export PYTHONPATH=\${PYTHONPATH:+\$PYTHONPATH:}$PYTHON_COMPAT_DIR &&
  export LD_LIBRARY_PATH=/usr/lib/x86_64-linux-gnu:/lib/x86_64-linux-gnu\${LD_LIBRARY_PATH:+:\$LD_LIBRARY_PATH} &&
  export LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libffi.so.7\${LD_PRELOAD:+:\$LD_PRELOAD} &&
  unset PYTORCH_CUDA_ALLOC_CONF &&
  export TYPEGUARD_DISABLE_PLUGIN_AUTOLOAD=1 &&
  source '$ROOT_DIR/perception_predictor/devel/setup.zsh' &&
  python3 -c 'from mesh_predict.pmp.models.pointclouds.simplepoint import Attention; print(Attention.__name__)'
"
