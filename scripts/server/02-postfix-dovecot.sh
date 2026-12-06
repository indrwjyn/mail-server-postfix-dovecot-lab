#!/usr/bin/env bash
# DebianServer - Langkah 5 sampai 10: Postfix, Dovecot, SASL, akun uji

# --- Langkah 5 (dialog Postfix: Internet Site, mail name gkn.co.id)
apt install -y postfix dovecot-core dovecot-imapd dovecot-pop3d bsd-mailx telnet
postconf mail_version; dovecot --version

# --- Langkah 6: parameter Postfix
echo "gkn.co.id" > /etc/mailname
postconf -e "myhostname = mail.gkn.co.id"
postconf -e "mydomain = gkn.co.id"
postconf -e "myorigin = /etc/mailname"
postconf -e "mydestination = \$myhostname, localhost.\$mydomain, localhost, \$mydomain"
postconf -e "home_mailbox = Maildir/"
postconf -e "mynetworks = 127.0.0.0/8 192.168.10.0/24"
postconf -e "inet_interfaces = all"
postconf -e "inet_protocols = ipv4"

# --- Langkah 7: Dovecot
sed -i 's|^mail_location = .*|mail_location = maildir:~/Maildir|' /etc/dovecot/conf.d/10-mail.conf
sed -i 's|^#\?disable_plaintext_auth = .*|disable_plaintext_auth = yes|' /etc/dovecot/conf.d/10-auth.conf
sed -i 's|^auth_mechanisms = .*|auth_mechanisms = plain login|' /etc/dovecot/conf.d/10-auth.conf
# socket SASL untuk Postfix (di dalam blok "service auth")
sed -i '/^service auth {/a\  unix_listener /var/spool/postfix/private/auth {\n    mode = 0660\n    user = postfix\n    group = postfix\n  }' /etc/dovecot/conf.d/10-master.conf
doveconf -n | grep -E 'mail_location|auth_mechanisms|disable_plaintext_auth'

# --- Langkah 8: SASL di Postfix
postconf -e "smtpd_sasl_type = dovecot"
postconf -e "smtpd_sasl_path = private/auth"
postconf -e "smtpd_sasl_auth_enable = yes"
postconf -e "smtpd_sasl_security_options = noanonymous"
postconf -e "smtpd_tls_auth_only = yes"

# --- Langkah 9: templat Maildir dibuat SEBELUM akun
maildirmake.dovecot /etc/skel/Maildir
adduser staff1      # isi password saat diminta
adduser staff2
ls -la /home/staff1/Maildir

# --- Langkah 10: restart dan uji
postfix check
systemctl restart postfix dovecot
ss -tlnp | grep -E ':(25|110|143|993|995) '
echo "Pesan uji dari CLI Postfix" | mail -s "Uji CLI 1" staff1@gkn.co.id
sleep 2
grep 'status=sent' /var/log/mail.log | tail -n 1
doveadm auth test staff1
