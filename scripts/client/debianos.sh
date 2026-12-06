#!/usr/bin/env bash
# DebianOS (client-pc, GUI), sebagai root

apt install -y bind9-dnsutils telnet curl openssl thunderbird

# Profil "Sambungan kabel 2" menjadi adapter lab (nama profil sesuai bahasa sistem)
nmcli con mod "Sambungan kabel 2" connection.interface-name enp0s8 connection.autoconnect yes \
  ipv4.method manual ipv4.addresses 192.168.10.60/24 ipv4.dns 192.168.10.25 \
  ipv4.dns-priority -1 ipv4.never-default yes
nmcli con up "Sambungan kabel 2"

ip -4 -br a
cat /etc/resolv.conf
dig MX gkn.co.id +short
ping -c 2 192.168.10.25
# Lalu buka Firefox ke http://mail.gkn.co.id/roundcube
