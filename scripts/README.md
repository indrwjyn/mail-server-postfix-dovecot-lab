# Skrip / Scripts

Perintah lab dalam bentuk skrip, urut sesuai alur. Skrip ini catatan perintah yang dipakai di lab, bukan installer otomatis. Baca dan jalankan per bagian, karena sebagian langkah interaktif (dialog Postfix, dialog `dbconfig-common`, `adduser`).

The lab commands as scripts, in lab order. They are a record of the commands used, not an unattended installer. Read and run them section by section because some steps are interactive (Postfix dialog, `dbconfig-common` dialog, `adduser`).

Password tidak disimpan di skrip. Password database dibaca lewat `read -rs`, password `staff1` dan `staff2` diisi saat `adduser`.
No password is stored in the scripts. The database password is read with `read -rs`, and the `staff1` and `staff2` passwords are typed during `adduser`.

| Berkas | VM | Isi |
| --- | --- | --- |
| `server/01-jaringan-dns.sh` | DebianServer | Hostname, jaringan, BIND9, zona forward dan reverse |
| `server/02-postfix-dovecot.sh` | DebianServer | Postfix, Dovecot, SASL, akun uji, Maildir |
| `server/03-roundcube.sh` | DebianServer | MariaDB, Apache2, Roundcube |
| `server/04-hardening.sh` | DebianServer | Relay, TLS, SPF, DKIM, DMARC, pemeriksaan log |
| `client/client-linux.sh` | client-linux | Resolver dan uji CLI |
| `client/debianos.sh` | DebianOS | Profil jaringan lab dan uji DNS |
