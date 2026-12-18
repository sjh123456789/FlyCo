#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ROOT_DIR="$(cd "$SCRIPT_DIR/.." && pwd)"

exec zsh "$SCRIPT_DIR/start_percept_refactor.zsh" \
  --min-height 0.3 \
  --cluster-tolerance 1.5 \
  --text-prompt "A large bronze He Zun ritual vessel with a square pedestal base, rounded body, flared rim, and decorative relief patterns." \
  --query-points "160,90,2,500,430,3" \
  --ns \
  --mesh-pc-topic /tracking/target_pointcloud \
  --mesh-min-input-points 50 \
  "$@"
