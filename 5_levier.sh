#!/usr/bin/env bash
set -euo pipefail

THRESH_RTT_MS=40

# Mesure average RTT with ping -q
# awk extract avg
rtt="$(sudo ip netns exec r1 ping -c 5 -q 10.0.1.2 \
  | awk -F'/' 'END{print $5}' \
  | sed 's/,/./g')"

# Fallback si parsing vide
rtt="${rtt:-999}"

# Debug lisible
echo "[DEBUG] rtt=${rtt}ms thresh=${THRESH_RTT_MS}ms"

# Comparaison float robuste (évite les bugs rtt_int=10999)
if awk -v r="$rtt" -v t="$THRESH_RTT_MS" 'BEGIN{exit !(r>t)}'; then
  # prefer WAN2
  sudo ip -n r1 route replace default via 10.0.2.2 metric 10
  sudo ip -n r1 route replace default via 10.0.1.2 metric 20
  echo "[STEER] WAN1 bad (rtt=${rtt}ms) -> prefer WAN2"
else
  # prefer WAN1
  sudo ip -n r1 route replace default via 10.0.1.2 metric 10
  sudo ip -n r1 route replace default via 10.0.2.2 metric 20
  echo "[STEER] WAN1 ok (rtt=${rtt}ms) -> prefer WAN1"
fi
