#!/usr/bin/env bash
# DebianServer (mail.gkn.co.id) - Langkah 1 sampai 4: jaringan, hostname, DNS
# Jalankan sebagai root. Baca dan jalankan per bagian.

# --- Langkah 1: hostname, zona waktu, /etc/hosts
hostnamectl set-hostname mail.gkn.co.id
timedatectl set-timezone Asia/Jakarta
printf '127.0.0.1\tlocalhost\n192.168.10.25\tmail.gkn.co.id mail\n\n::1\tlocalhost ip6-localhost ip6-loopback\nff02::1\tip6-allnodes\nff02::2\tip6-allrouters\n' > /etc/hosts

# Adapter lab: edit /etc/network/interfaces, blok enp0s8 menjadi
#   auto enp0s8
#   iface enp0s8 inet static
#       address 192.168.10.25/24
# (tanpa gateway, internet lewat adapter NAT enp0s3). Pada lab ini alamat lama .15 diganti:
sed -i 's#192.168.10.15/24#192.168.10.25/24#' /etc/network/interfaces
sed -i '/^nameserver /d' /etc/network/interfaces
echo "nameserver 10.0.2.3" > /etc/resolv.conf      # sementara, untuk apt
ip addr flush dev enp0s8
ifdown --force enp0s8; ifup enp0s8
ip link set dev enp0s8 up                           # interface sempat DOWN setelah ifdown
hostnamectl; ip -4 -br a

apt update
apt install -y bind9 bind9-utils bind9-dnsutils rsyslog
named -v

# --- Langkah 2: opsi BIND dan zona forward
cp configs/server/named.conf.options /etc/bind/named.conf.options   # forwarder 8.8.8.8 dan 1.1.1.1
cat >> /etc/bind/named.conf.local <<'EOF'
zone "gkn.co.id" {
    type master;
    file "/etc/bind/db.gkn.co.id";
};

zone "10.168.192.in-addr.arpa" {
    type master;
    file "/etc/bind/db.192.168.10";
};
EOF

cat > /etc/bind/db.gkn.co.id <<'EOF'
$TTL    604800
@       IN      SOA     ns1.gkn.co.id. admin.gkn.co.id. (
                        2026120401
                        604800
                        86400
                        2419200
                        604800 )
@       IN      NS      ns1.gkn.co.id.
@       IN      MX      10 mail.gkn.co.id.
ns1     IN      A       192.168.10.25
mail    IN      A       192.168.10.25
EOF

# --- Langkah 3: zona reverse
cp configs/server/db.192.168.10 /etc/bind/db.192.168.10

# --- Langkah 4: validasi dan uji
named-checkconf
named-checkzone gkn.co.id /etc/bind/db.gkn.co.id
named-checkzone 10.168.192.in-addr.arpa /etc/bind/db.192.168.10
systemctl restart bind9
printf 'search gkn.co.id\nnameserver 192.168.10.25\n' > /etc/resolv.conf
dig MX gkn.co.id +short
dig -x 192.168.10.25 +short
dig A mail.gkn.co.id +short
dig deb.debian.org +short        # menguji forwarder
