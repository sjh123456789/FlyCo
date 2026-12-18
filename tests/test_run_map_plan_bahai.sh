#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cat > "$TMP_DIR/tmux" <<'EOF'
#!/usr/bin/env bash
printf '<%s>' "$@" >> "$TMUX_LOG"
printf '\n' >> "$TMUX_LOG"
EOF

cat > "$TMP_DIR/sleep" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF

cat > "$TMP_DIR/pgrep" <<'EOF'
#!/usr/bin/env bash
exit 1
EOF

chmod +x "$TMP_DIR/tmux" "$TMP_DIR/sleep" "$TMP_DIR/pgrep"

TMUX_LOG="$TMP_DIR/tmux.log" \
PATH="$TMP_DIR:$PATH" \
zsh "$ROOT_DIR/planner_simulator/script/run_map_plan_bahai.sh" >/dev/null

pane_targets=(
  "map_plan:0.0"
  "map_plan:0.1"
  "map_plan:0.2"
  "map_plan:0.3"
)

for pane_target in "${pane_targets[@]}"; do
  line="$(grep -F "<send-keys><-t><$pane_target>" "$TMP_DIR/tmux.log" | tail -1 || true)"
  if [[ "$line" != *"<zsh -lc "* ]]; then
    echo "Expected zsh -lc wrapper for pane: $pane_target" >&2
    echo "Recorded tmux command: $line" >&2
    exit 1
  fi
done
