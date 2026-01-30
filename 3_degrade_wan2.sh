#!/usr/bin/env bash
set -euo pipefail

# Clear old qdiscs
sudo ip netns exec r1 tc qdisc del dev r1-w1 root 2>/dev/null || true
sudo ip netns exec r1 tc qdisc del dev r1-w2 root 2>/dev/null || true

# WAN1: almost clean
sudo ip netns exec r1 tc qdisc add dev r1-w1 root netem delay 10ms loss 0.1%

# WAN2: less effective
sudo ip netns exec r1 tc qdisc add dev r1-w2 root netem delay 60ms loss 1%

echo "[OK] WAN impairments applied"

