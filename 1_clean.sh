#!/usr/bin/env bash
set -euo pipefail

for ns in c1 c2 r1 r2 inet; do
  sudo ip netns del "$ns" 2>/dev/null || echo "$ns not found"
done

echo "[OK] namespaces deleted"

