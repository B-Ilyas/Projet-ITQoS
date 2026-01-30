#!/usr/bin/env bash
set -euo pipefail

mkdir -p results

# Clean old iperf3 servers
sudo ip netns exec c2 pkill -f "iperf3 -s" 2>/dev/null || true

# Init 3 servers (BE / AF / EF)
sudo ip netns exec c2 iperf3 -s -D -p 5202
sudo ip netns exec c2 iperf3 -s -D -p 5201  
sudo ip netns exec c2 iperf3 -s -D -p 5001  

# Fast check
sudo ip netns exec c2 ss -lntup | grep -E ":(5201|5202|5001)" | tee results/iperf_listen.txt

# Ping baseline (latency)
sudo ip netns exec c1 ping -c 20 10.0.3.2 | tee results/ping_baseline.txt

# Trafic BE (bulk TCP, 4 flow)
sudo ip netns exec c1 iperf3 -c 10.0.3.2 -p 5202 -t 20 -P 4 -J > results/iperf_be.json

# Trafic AF (TCP)
sudo ip netns exec c1 iperf3 -c 10.0.3.2 -p 5201 -t 20 -J > results/iperf_af.json

# Trafic EF (UDP, few latency), 2 Mbps
sudo ip netns exec c1 iperf3 -c 10.0.3.2 -p 5001 -u -b 2M -t 20 -J > results/iperf_ef.json

#Qos evidence
sudo ip netns exec r1 tc -s class show dev r1-w1 > results/tc_classes.txt
sudo ip netns exec r1 tc -s qdisc show dev r1-w1  > results/tc_qdisc.txt

echo "[OK] tests done. Files written in results/:"
ls -1 results/

