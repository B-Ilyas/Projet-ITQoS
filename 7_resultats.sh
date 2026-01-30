#!/usr/bin/env bash
set -euo pipefail
mkdir -p results

echo "=== ROUTES r1 ===" > results/summary.txt
sudo ip -n r1 route show >> results/summary.txt

echo -e "\n=== TC CLASSES r1-w1 ===" >> results/summary.txt
sudo ip netns exec r1 tc -s class show dev r1-w1 >> results/summary.txt

echo -e "\n=== WAN IMPAIRMENTS ===" >> results/summary.txt
sudo ip netns exec r1 tc qdisc show dev r1-w1 >> results/summary.txt
sudo ip netns exec r1 tc qdisc show dev r1-w2 >> results/summary.txt

echo "[OK] summary written to results/summary.txt"

