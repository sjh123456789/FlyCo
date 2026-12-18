#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

exec zsh "$SCRIPT_DIR/start_percept_refactor.zsh" \
  --min-height 0.3 \
  --cluster-tolerance 1.5 \
  --cluster-config-file "$SCRIPT_DIR/../src/sam_tracking/config/cluster_y20.yaml" \
  --text-prompt "A large gray Y-20 military transport aircraft with high-mounted swept wings, four jet engines, and a T-tail." \
  --ns \
  "$@"
