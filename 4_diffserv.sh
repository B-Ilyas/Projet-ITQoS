#!/usr/bin/env bash
set -euo pipefail

apply_qos() {
  local DEV="$1"

  # Clean old
  sudo ip netns exec r1 tc qdisc del dev "$DEV" root 2>/dev/null || true

  # Root HTB : total 10Mbit (bottleneck)
  sudo ip netns exec r1 tc qdisc add dev "$DEV" root handle 1: htb default 30
  sudo ip netns exec r1 tc class add dev "$DEV" parent 1: classid 1:1 htb rate 10mbit ceil 10mbit

  # EF / AF / BE
  sudo ip netns exec r1 tc class add dev "$DEV" parent 1:1 classid 1:10 htb rate 3mbit ceil 10mbit prio 0
  sudo ip netns exec r1 tc class add dev "$DEV" parent 1:1 classid 1:20 htb rate 4mbit ceil 10mbit prio 1
  sudo ip netns exec r1 tc class add dev "$DEV" parent 1:1 classid 1:30 htb rate 3mbit ceil 10mbit prio 2

  # fq_codel per class
  sudo ip netns exec r1 tc qdisc add dev "$DEV" parent 1:10 handle 10: fq_codel
  sudo ip netns exec r1 tc qdisc add dev "$DEV" parent 1:20 handle 20: fq_codel
  sudo ip netns exec r1 tc qdisc add dev "$DEV" parent 1:30 handle 30: fq_codel

  # DSCP filters (match DS field)
  # EF (46) => dsfield 0xb8 mask 0xfc
  sudo ip netns exec r1 tc filter add dev "$DEV" protocol ip parent 1: prio 1 u32 \
    match ip dsfield 0xb8 0xfc flowid 1:10

  # AF31 (26) => dsfield 0x68 mask 0xfc
  sudo ip netns exec r1 tc filter add dev "$DEV" protocol ip parent 1: prio 2 u32 \
    match ip dsfield 0x68 0xfc flowid 1:20
}

# MARKING (edge) : done 1 time (works for all WAN)
sudo ip netns exec r1 iptables -t mangle -F 2>/dev/null || true
sudo ip netns exec r1 iptables -t mangle -A PREROUTING -p udp --dport 5001 -j DSCP --set-dscp 46
sudo ip netns exec r1 iptables -t mangle -A PREROUTING -p tcp --dport 5201 -j DSCP --set-dscp 26

apply_qos "r1-w1"
apply_qos "r1-w2"

echo "[OK] DiffServ QoS applied on r1-w1 AND r1-w2"

