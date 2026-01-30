#!/usr/bin/env bash
set -euo pipefail

# Namespaces
for ns in c1 c2 r1 r2 inet; do
  sudo ip netns add "$ns"
  sudo ip -n "$ns" link set lo up
done

# Helper to create veth pair between namespaces
mklink () {
  local ns1=$1 if1=$2 ip1=$3
  local ns2=$4 if2=$5 ip2=$6
  sudo ip link add "$if1" type veth peer name "$if2"
  sudo ip link set "$if1" netns "$ns1"
  sudo ip link set "$if2" netns "$ns2"
  sudo ip -n "$ns1" addr add "$ip1" dev "$if1"
  sudo ip -n "$ns2" addr add "$ip2" dev "$if2"
  sudo ip -n "$ns1" link set "$if1" up
  sudo ip -n "$ns2" link set "$if2" up
}

# LANs
mklink c1 c1-r1 10.0.0.2/24   r1 r1-c1 10.0.0.1/24
mklink r2 r2-c2 10.0.3.1/24   c2 c2-r2 10.0.3.2/24

# WAN1: r1 <-> inet
mklink r1 r1-w1 10.0.1.1/24   inet inet-w1 10.0.1.2/24
# WAN2: r1 <-> inet (second link)
mklink r1 r1-w2 10.0.2.1/24   inet inet-w2 10.0.2.2/24

# inet <-> r2 (single)
mklink inet inet-r2 10.0.4.1/24 r2 r2-inet 10.0.4.2/24

# Enable routing
sudo ip netns exec r1 sysctl -w net.ipv4.ip_forward=1 >/dev/null
sudo ip netns exec inet sysctl -w net.ipv4.ip_forward=1 >/dev/null
sudo ip netns exec r2 sysctl -w net.ipv4.ip_forward=1 >/dev/null

# Default routes
sudo ip -n c1 route add default via 10.0.0.1
sudo ip -n c2 route add default via 10.0.3.1

# r2 routes back to c1 via inet
sudo ip -n r2 route add 10.0.0.0/24 via 10.0.4.1

# inet knows LANs behind r1 and r2
sudo ip -n inet route add 10.0.0.0/24 via 10.0.1.1
sudo ip -n inet route add 10.0.3.0/24 via 10.0.4.2

# r1 policy: two default routes with metrics (WAN1 primary)
sudo ip -n r1 route add default via 10.0.1.2 metric 10
sudo ip -n r1 route add default via 10.0.2.2 metric 20

# Basic connectivity check
sudo ip netns exec c1 ping -c 1 10.0.3.2 >/dev/null

echo "[OK] topology up"

