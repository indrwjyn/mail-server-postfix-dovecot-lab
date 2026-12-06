#!/usr/bin/env bash
# DebianServer - Langkah 15 sampai 21: relay, TLS, SPF, DKIM, DMARC, log

# --- Langkah 15: anti open relay
postconf -e "smtpd_relay_restrictions = permit_mynetworks, permit_sasl_authenticated, reject_unauth_destination"
postconf -e "smtpd_recipient_restrictions = permit_mynetworks, permit_sasl_authenticated, reject_unauth_destination"
systemctl reload postfix
# Uji (opsional): persempit sementara lalu uji telnet dari client-linux, kemudian kembalikan
#   postconf -e "mynetworks = 127.0.0.0/8"; systemctl reload postfix
#   (client-linux) telnet mail.gkn.co.id 25 -> RCPT TO:<korban@example.com> -> 554 5.7.1 Relay access denied
#   postconf -e "mynetworks = 127.0.0.0/8 192.168.10.0/24"; systemctl reload postfix

# --- Langkah 16: TLS
mkdir -p /etc/ssl/gkn
openssl req -x509 -nodes -days 365 -newkey rsa:2048 \
    -keyout /etc/ssl/gkn/mail.gkn.co.id.key \
    -out /etc/ssl/gkn/mail.gkn.co.id.crt \
    -subj "/C=ID/ST=Jawa Tengah/L=Surakarta/O=PT Global Komunikasi Nusantara/CN=mail.gkn.co.id" \
    -addext "subjectAltName=DNS:mail.gkn.co.id"
chmod 600 /etc/ssl/gkn/mail.gkn.co.id.key
postconf -e "smtpd_tls_cert_file = /etc/ssl/gkn/mail.gkn.co.id.crt"
postconf -e "smtpd_tls_key_file = /etc/ssl/gkn/mail.gkn.co.id.key"
postconf -e "smtpd_tls_security_level = may"
postconf -e "smtpd_tls_protocols = >=TLSv1.2"
postconf -e "smtpd_tls_mandatory_protocols = >=TLSv1.2"
postconf -e "smtp_tls_security_level = may"
postconf -e "smtpd_tls_loglevel = 1"
cat configs/server/postfix-master-submission.txt >> /etc/postfix/master.cf
sed -i 's|^ssl = .*|ssl = yes|' /etc/dovecot/conf.d/10-ssl.conf
sed -i 's|^ssl_cert = .*|ssl_cert = </etc/ssl/gkn/mail.gkn.co.id.crt|' /etc/dovecot/conf.d/10-ssl.conf
sed -i 's|^ssl_key = .*|ssl_key = </etc/ssl/gkn/mail.gkn.co.id.key|' /etc/dovecot/conf.d/10-ssl.conf
sed -i 's|^#\?ssl_min_protocol = .*|ssl_min_protocol = TLSv1.2|' /etc/dovecot/conf.d/10-ssl.conf
postfix check
systemctl restart postfix dovecot

# --- Langkah 17: SPF
sed -i 's/2026120401/2026120402/' /etc/bind/db.gkn.co.id
echo '@       IN      TXT     "v=spf1 mx ip4:192.168.10.25 -all"' >> /etc/bind/db.gkn.co.id
named-checkzone gkn.co.id /etc/bind/db.gkn.co.id && systemctl reload bind9

# --- Langkah 18: DKIM
apt install -y opendkim opendkim-tools
mkdir -p /etc/opendkim/keys/gkn.co.id
opendkim-genkey -b 2048 -s mail -d gkn.co.id -D /etc/opendkim/keys/gkn.co.id
chown -R opendkim:opendkim /etc/opendkim
chmod 600 /etc/opendkim/keys/gkn.co.id/mail.private
cp /etc/opendkim.conf /etc/opendkim.conf.bak
cp configs/server/opendkim.conf /etc/opendkim.conf
cp configs/server/key.table configs/server/signing.table configs/server/trusted.hosts /etc/opendkim/
postconf -e "milter_default_action = accept"
postconf -e "smtpd_milters = inet:127.0.0.1:8891"
postconf -e "non_smtpd_milters = \$smtpd_milters"
systemctl restart opendkim postfix
sed -i 's/2026120402/2026120403/' /etc/bind/db.gkn.co.id
cat /etc/opendkim/keys/gkn.co.id/mail.txt >> /etc/bind/db.gkn.co.id   # kunci PUBLIK
named-checkzone gkn.co.id /etc/bind/db.gkn.co.id && systemctl reload bind9
opendkim-testkey -d gkn.co.id -s mail -k /etc/opendkim/keys/gkn.co.id/mail.private -vvv

# --- Langkah 19: DMARC
sed -i 's/2026120403/2026120404/' /etc/bind/db.gkn.co.id
echo '_dmarc  IN      TXT     "v=DMARC1; p=reject; rua=mailto:postmaster@gkn.co.id"' >> /etc/bind/db.gkn.co.id
named-checkzone gkn.co.id /etc/bind/db.gkn.co.id && systemctl reload bind9
dig TXT gkn.co.id +short
dig TXT mail._domainkey.gkn.co.id +short
dig TXT _dmarc.gkn.co.id +short

# --- Langkah 20 dan 21: bukti dan log
grep -h -A3 '^DKIM-Signature' /home/staff2/Maildir/*/* | head -n 8
grep opendkim /var/log/mail.log | tail -n 3
grep -E 'status=(sent|deferred|bounced)' /var/log/mail.log | tail -n 6
