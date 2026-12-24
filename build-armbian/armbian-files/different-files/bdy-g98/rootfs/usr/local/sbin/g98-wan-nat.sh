#!/bin/bash
set -u

WAN_IFACES="eth2 eth3"
IPT="iptables"

log() { echo "g98-wan-nat: $*"; }

# Wait for the two 2.5GbE WAN ports to appear.
for _ in $(seq 1 60); do
    found=0
    for w in $WAN_IFACES; do
        [ -e "/sys/class/net/$w" ] && found=1
    done
    [ "$found" -eq 1 ] && break
    sleep 0.5
done

echo 1 > /proc/sys/net/ipv4/ip_forward

$IPT -P FORWARD ACCEPT

for w in $WAN_IFACES; do
    [ -e "/sys/class/net/$w" ] || continue
    if ! $IPT -t nat -C POSTROUTING -o "$w" -j MASQUERADE 2>/dev/null; then
        $IPT -t nat -A POSTROUTING -o "$w" -j MASQUERADE
        log "added MASQUERADE on $w"
    else
        log "MASQUERADE on $w already present"
    fi
done
