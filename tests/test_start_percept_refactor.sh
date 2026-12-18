#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
TMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TMP_DIR"' EXIT

cat > "$TMP_DIR/tmux" <<'EOF'
#!/usr/bin/env bash
if [[ "${1:-}" == "has-session" ]]; then
  exit 1
fi
printf '<%s>' "$@" >> "$TMUX_LOG"
printf '\n' >> "$TMUX_LOG"
exit 0
EOF

cat > "$TMP_DIR/sleep" <<'EOF'
#!/usr/bin/env bash
exit 0
EOF

chmod +x "$TMP_DIR/tmux" "$TMP_DIR/sleep"

TMUX_LOG="$TMP_DIR/tmux.log" \
TMPDIR="$TMP_DIR" \
PATH="$TMP_DIR:$PATH" \
NO_ATTACH=1 \
zsh "$ROOT_DIR/perception_predictor/scripts/start_percept_refactor.zsh" \
  --no-ui \
  --text-prompt "test target" >/dev/null

if ! grep -Fq "$TMP_DIR/flyco_python_compat" "$TMP_DIR/tmux.log"; then
  echo "Expected perception commands to use an isolated PyKDL compatibility directory" >&2
  exit 1
fi

if grep -Fq "/usr/lib/python3/dist-packages" "$TMP_DIR/tmux.log"; then
  echo "Perception commands must not expose all system dist-packages" >&2
  exit 1
fi

if ! grep -Fq "LD_LIBRARY_PATH=/usr/lib/x86_64-linux-gnu:/lib/x86_64-linux-gnu" "$TMP_DIR/tmux.log"; then
  echo "Expected perception commands to prefer the system dynamic libraries" >&2
  exit 1
fi

if ! grep -Fq "LD_PRELOAD=/usr/lib/x86_64-linux-gnu/libffi.so.7" "$TMP_DIR/tmux.log"; then
  echo "Expected perception commands to preload the compatible system libffi" >&2
  exit 1
fi

if ! grep -Fq "PYTORCH_CUDA_ALLOC_CONF=max_split_size_mb:64" "$TMP_DIR/tmux.log"; then
  echo "Expected perception commands to set the supported PyTorch CUDA allocator fragmentation guard" >&2
  exit 1
fi

if ! grep -Fq "TYPEGUARD_DISABLE_PLUGIN_AUTOLOAD=1" "$TMP_DIR/tmux.log"; then
  echo "Expected perception commands to disable incompatible Typeguard plugin autoload" >&2
  exit 1
fi

if ! grep -Fq "\\&\\ wait" "$TMP_DIR/tmux.log"; then
  echo "Expected tracking launch to wait after publishing the initial text prompt" >&2
  exit 1
fi
