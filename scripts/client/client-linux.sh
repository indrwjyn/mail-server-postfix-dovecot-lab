#!/usr/bin/env bash
# client-linux (192.168.10.50), sebagai root

# Resolver mengarah ke BIND di server
sed -i '/^nameserver /d' /etc/network/interfaces
chattr -i /etc/resolv.conf 2>/dev/null
printf 'search gkn.co.id\nnameserver 192.168.10.25\n' > /etc/resolv.conf

ip -4 -br a
dig MX gkn.co.id +short
ping -c 2 192.168.10.25

# Uji SMTP manual (Langkah 10), ketik baris satu per satu:
#   telnet mail.gkn.co.id 25
#   EHLO client-linux.gkn.co.id / MAIL FROM:<staff2@gkn.co.id> / RCPT TO:<staff1@gkn.co.id> / DATA / ... / . / QUIT

# Uji web dan TLS (Langkah 14 dan 16)
curl -I http://mail.gkn.co.id/roundcube/
openssl s_client -connect mail.gkn.co.id:25  -starttls smtp -brief < /dev/null
openssl s_client -connect mail.gkn.co.id:587 -starttls smtp -brief < /dev/null
openssl s_client -connect mail.gkn.co.id:143 -starttls imap -brief < /dev/null
openssl s_client -connect mail.gkn.co.id:993 -brief < /dev/null
