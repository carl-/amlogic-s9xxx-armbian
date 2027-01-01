#!/bin/bash
# Armbian image customization for BDY-G98.
# Runs inside the target rootfs (chroot) during the Armbian build.
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive

# dnsmasq is installed from the distribution package; its service unit manages it.
apt-get update
apt-get -y install --no-install-recommends dnsmasq nftables

# Make sure dnsmasq reads our drop-in configuration from /etc/dnsmasq.d.
if [ -f /etc/dnsmasq.conf ] && ! grep -q '^conf-dir=/etc/dnsmasq.d' /etc/dnsmasq.conf; then
    echo 'conf-dir=/etc/dnsmasq.d/,*.conf' >> /etc/dnsmasq.conf
fi

# BDY-G98 uses systemd-networkd; remove NetworkManager / netplan from the image.
for pkg in network-manager network-manager-openvpn netplan.io netplan-generator python3-netplan libnetplan1 wpasupplicant; do
    if dpkg-query -W -f='${Status}' "$pkg" 2>/dev/null | grep -q 'install ok installed'; then
        apt-get -y purge "$pkg"
    fi
done
apt-get -y autoremove --purge
apt-get -y clean
rm -rf /etc/NetworkManager /etc/netplan

# Enable systemd-networkd and the package-provided dnsmasq service.
systemctl enable systemd-networkd.service systemd-networkd.socket
systemctl disable systemd-networkd-wait-online.service || true
systemctl enable dnsmasq.service

# dnsmasq binds to br0, which is created by systemd-networkd: start it afterwards.
mkdir -p /etc/systemd/system/dnsmasq.service.d
cat > /etc/systemd/system/dnsmasq.service.d/10-after-networkd.conf <<'EOF'
[Unit]
After=systemd-networkd.service
Wants=systemd-networkd.service
EOF

mkdir -p /var/lib/misc
