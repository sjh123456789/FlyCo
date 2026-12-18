#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
NODE_FILE="$ROOT_DIR/perception_predictor/src/mesh_predict/src/mesh_predict/ros/node.py"

grep -Fq 'torch.cuda.OutOfMemoryError' "$NODE_FILE"
grep -Fq 'torch.cuda.empty_cache()' "$NODE_FILE"
grep -Fq 'CUDA out of memory during point cloud prediction' "$NODE_FILE"
