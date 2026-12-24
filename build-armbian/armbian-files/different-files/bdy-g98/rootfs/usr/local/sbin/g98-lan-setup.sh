#!/bin/bash
set -u

BRIDGE="br0"
ADDRESS="192.168.98.1/24"
PORTS="lan1 lan2 lan3 lan4 lan5 lan6 lan7 lan8"

log() { echo "g98-lan: $*"; }

# Wait for the YT9215 DSA ports to be created by the kernel.
for _ in $(seq 1 60); do
    missing=0
    for p in $PORTS; do
        [ -e "/sys/class/net/$p" ] || missing=1
    done
    [ "$missing" -eq 0 ] && break
    sleep 0.5
done

# The two GMACs are DSA conduits; keep them up without host addresses.
for c in eth0 eth1; do
    [ -e "/sys/class/net/$c" ] && ip link set dev "$c" up 2>/dev/null || true
done

ip link set dev "$BRIDGE" down 2>/dev/null || true
ip link del dev "$BRIDGE" 2>/dev/null || true
ip link add name "$BRIDGE" type bridge
ip link set dev "$BRIDGE" up
ip addr add "$ADDRESS" dev "$BRIDGE"

for p in $PORTS; do
    if [ -e "/sys/class/net/$p" ]; then
        ip addr flush dev "$p" 2>/dev/null || true
        ip link set dev "$p" master "$BRIDGE"
        ip link set dev "$p" up
    else
        log "missing interface $p"
    fi
done
