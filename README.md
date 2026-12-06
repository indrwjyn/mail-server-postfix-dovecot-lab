🇮🇩 Bahasa Indonesia | [🇬🇧 English](README.en.md)

# Mail Server Lab: Postfix, Dovecot, Roundcube, dan SPF/DKIM/DMARC (Debian 12)

Dokumentasi lab mail server di VirtualBox: DNS dengan BIND9, Postfix, Dovecot, Roundcube, TLS, SPF, DKIM, dan DMARC. Ini lab di lingkungan virtual untuk belajar, bukan konfigurasi produksi. Semua password di repo ini sudah diganti placeholder dan screenshot yang memuat password sudah disensor.

## Masalah yang disimulasikan

PT Global Komunikasi Nusantara (fiktif) memakai layanan email pihak ketiga yang kurang fleksibel dan punya batas kuota. Manajemen meminta mail server sendiri berbasis open source untuk domain `gkn.co.id`. Server harus aman dan terenkripsi, punya webmail yang mudah dipakai karyawan non-teknis, dan punya perlindungan reputasi domain supaya email karyawan tidak dianggap spam oleh penyedia email publik. Lab ini membangun semuanya dari nol di Debian 12.

## Topologi

```mermaid
flowchart LR
  NET(("Internet<br/>lewat NAT VirtualBox"))
  subgraph LAB["Internal Network sinergi-lab : 192.168.10.0/24"]
    MAIL["DebianServer - mail.gkn.co.id<br/>192.168.10.25<br/>BIND9, Postfix, Dovecot, MariaDB,<br/>Apache2, Roundcube, OpenDKIM"]
    CLI["client-linux - 192.168.10.50<br/>klien CLI: dig, telnet, openssl, curl"]
    GUI["DebianOS (client-pc) - 192.168.10.60<br/>klien GUI XFCE: Firefox untuk Roundcube"]
  end
  CLI -->|"DNS, SMTP, IMAP"| MAIL
  GUI -->|"DNS, HTTP Roundcube"| MAIL
  MAIL -.->|"Adapter 1 NAT (apt)"| NET
```

Alur surat dan diagram tambahan ada di [docs/topologi.md](docs/topologi.md).

| VM | OS | IP | Peran |
| --- | --- | --- | --- |
| DebianServer | Debian 12 (tanpa desktop) | 192.168.10.25 | DNS (BIND9), MTA (Postfix), IMAP/POP3 (Dovecot), webmail (Roundcube), DKIM (OpenDKIM) |
| client-linux | Debian 12 (tanpa desktop) | 192.168.10.50 | Klien CLI untuk `dig`, `telnet`, `openssl s_client`, `curl` |
| DebianOS | Debian 12 XFCE | 192.168.10.60 | Klien GUI, membuka Roundcube lewat Firefox |

Domain: `gkn.co.id` (fiktif, dilayani BIND9 lokal). Hostname mail server: `mail.gkn.co.id`.

Setiap VM memakai Adapter 1 (NAT) untuk mengunduh paket dan Adapter 2 (Internal Network `sinergi-lab`) untuk jaringan lab. Rincian ada di [L.2](screenshots/L.2.png), [L.3](screenshots/L.3.png), dan [L.4](screenshots/L.4.png).

Versi dari repositori Debian 12: BIND 9.18.49, Postfix 3.7.11, Dovecot 2.3.19.1, MariaDB 10.11.19, Roundcube 1.6.5, OpenDKIM 2.11.0.

## Isi lab

1. **DNS.** Zona forward dan reverse untuk `gkn.co.id`, diuji dengan `dig MX`, `dig -x`, dan `dig A` (gambar 1.x sampai 4.x, K.1, K.2).
2. **Postfix dan Dovecot.** Maildir, autentikasi SASL lewat socket Dovecot, akun uji `staff1` dan `staff2`, serta uji lewat `mail`, `doveadm`, dan `telnet` (gambar 5.x sampai 10.x).
3. **Roundcube.** MariaDB, Apache2, dan konfigurasi Roundcube 1.6, diuji dari browser (gambar 11.x sampai 14.x).
4. **Hardening.** Anti open relay, TLS (STARTTLS dan IMAPS), SPF, DKIM, DMARC, dan analisis log (gambar 15.x sampai 21.x).

## Ringkasan hasil

- DNS konsisten: MX menunjuk `mail.gkn.co.id`, PTR 192.168.10.25 kembali ke nama yang sama ([4.2](screenshots/4.2.png)).
- Surat antar `staff1` dan `staff2` terkirim lewat CLI, telnet dari client-linux, dan Roundcube ([10.2](screenshots/10.2.png), [10.4](screenshots/10.4.png), [14.4](screenshots/14.4.png)).
- Relay ke domain luar ditolak dengan `554 5.7.1 Relay access denied`, sedangkan tujuan lokal tetap diterima ([15.2](screenshots/15.2.png)).
- TLS 1.3 aktif pada SMTP port 25 dan 587 serta IMAP port 143 dan 993 ([16.4](screenshots/16.4.png), [16.5](screenshots/16.5.png), [16.6](screenshots/16.6.png)).
- Record SPF, DKIM, dan DMARC terbit di DNS ([19.2](screenshots/19.2.png)) dan surat keluar dari Roundcube membawa header `DKIM-Signature` ([20.3](screenshots/20.3.png)).
- Log menunjukkan status `sent` untuk surat lokal dan `bounced` untuk tujuan yang menolak ([21.1](screenshots/21.1.png), [21.2](screenshots/21.2.png)).

## Bukti per langkah

Semua screenshot ditampilkan berurutan sesuai alur lab. Berkas aslinya ada di folder [screenshots](screenshots).

### Persiapan lab

Tiga VM dipakai: DebianServer sebagai mail server, client-linux sebagai klien CLI, dan DebianOS sebagai klien GUI. Diagram topologi (L.1) ada di bagian Topologi di atas.

**L.2.** VirtualBox: DebianServer (Debian 12, 1024 MB) dengan Adapter 1 NAT dan Adapter 2 Internal Network `sinergi-lab`.

[![L.2](screenshots/L.2.png)](screenshots/L.2.png)

**L.3.** VirtualBox: client-linux (Debian 12, 1024 MB) dengan pengaturan jaringan yang sama seperti server.

[![L.3](screenshots/L.3.png)](screenshots/L.3.png)

**L.4.** VirtualBox: DebianOS (Debian 12 XFCE, 2048 MB), klien GUI untuk mengakses Roundcube.

[![L.4](screenshots/L.4.png)](screenshots/L.4.png)

### Tugas 1: DNS (A, MX, PTR)

BIND9 menjadi DNS otoritatif untuk `gkn.co.id` dengan A, MX, dan PTR. Klien diarahkan ke DNS ini.

**1.1.** DebianServer: hostname `mail.gkn.co.id`, Debian 12 (kernel 6.1.0-56), dan IP 192.168.10.25/24 pada `enp0s8`.

[![1.1](screenshots/1.1.png)](screenshots/1.1.png)

**1.2.** DebianServer: paket BIND9 (versi 9.18.49) dan rsyslog terpasang, layanan `named` dan `rsyslog` berstatus active.

[![1.2](screenshots/1.2.png)](screenshots/1.2.png)

**2.1.** DebianServer: `named.conf.options` (forwarder 8.8.8.8 dan 1.1.1.1, DNSSEC dimatikan) dan `named.conf.local` (zona forward dan reverse).

[![2.1](screenshots/2.1.png)](screenshots/2.1.png)

**2.2.** DebianServer: isi `db.gkn.co.id` berisi SOA, NS, MX, dan A record.

[![2.2](screenshots/2.2.png)](screenshots/2.2.png)

**3.1.** DebianServer: isi `db.192.168.10` dengan PTR 25 yang menunjuk ke `mail.gkn.co.id`.

[![3.1](screenshots/3.1.png)](screenshots/3.1.png)

**4.1.** DebianServer: `named-checkzone` untuk kedua zona berstatus OK dan layanan BIND9 active (running).

[![4.1](screenshots/4.1.png)](screenshots/4.1.png)

**4.2.** DebianServer: `dig MX`, `dig -x`, dan `dig A` menjawab `10 mail.gkn.co.id.`, `mail.gkn.co.id.`, dan `192.168.10.25`.

[![4.2](screenshots/4.2.png)](screenshots/4.2.png)

**K.1.** client-linux: IP 192.168.10.50, resolver 192.168.10.25, dan `dig MX gkn.co.id` berhasil.

[![K.1](screenshots/K.1.png)](screenshots/K.1.png)

**K.2.** DebianOS (client-pc): IP 192.168.10.60, resolver 192.168.10.25, dan `dig MX gkn.co.id` berhasil.

[![K.2](screenshots/K.2.png)](screenshots/K.2.png)

### Tugas 2: Postfix dan Dovecot

Postfix menerima surat dan menyimpannya ke Maildir, Dovecot melayani IMAP dan POP3 serta autentikasi SASL untuk Postfix.

**5.1.** DebianServer: dialog Postfix Configuration, System mail name diisi `gkn.co.id`.

[![5.1](screenshots/5.1.png)](screenshots/5.1.png)

**5.2.** DebianServer: Postfix 3.7.11 dan Dovecot 2.3.19.1 terpasang.

[![5.2](screenshots/5.2.png)](screenshots/5.2.png)

**6.1.** DebianServer: parameter utama Postfix (`myhostname`, `mydomain`, `myorigin`, `mydestination`, `home_mailbox`, `mynetworks`).

[![6.1](screenshots/6.1.png)](screenshots/6.1.png)

**7.1.** DebianServer: Dovecot memakai `mail_location = maildir:~/Maildir` dengan `disable_plaintext_auth` dan `auth_mechanisms`.

[![7.1](screenshots/7.1.png)](screenshots/7.1.png)

**7.2.** DebianServer: blok `service auth` dengan socket `/var/spool/postfix/private/auth` untuk SASL Postfix.

[![7.2](screenshots/7.2.png)](screenshots/7.2.png)

**8.1.** DebianServer: parameter `smtpd_sasl_*` dan `smtpd_tls_auth_only` pada Postfix.

[![8.1](screenshots/8.1.png)](screenshots/8.1.png)

**9.1.** DebianServer: `adduser` untuk `staff1` dan `staff2` (kata sandi tidak tampil di layar).

[![9.1](screenshots/9.1.png)](screenshots/9.1.png)

**9.2.** DebianServer: struktur Maildir (`cur`, `new`, `tmp`) milik `staff1` dan `staff2`.

[![9.2](screenshots/9.2.png)](screenshots/9.2.png)

**10.1.** DebianServer: Postfix dan Dovecot berjalan, port 25, 110, 143, 993, dan 995 berstatus LISTEN.

[![10.1](screenshots/10.1.png)](screenshots/10.1.png)

**10.2.** DebianServer: log `status=sent`, berkas baru di `Maildir/new`, dan `doveadm auth test staff1` berhasil.

[![10.2](screenshots/10.2.png)](screenshots/10.2.png)

**10.3.** client-linux: sesi SMTP manual lewat `telnet mail.gkn.co.id 25` sampai `250 2.0.0 Ok: queued`.

[![10.3](screenshots/10.3.png)](screenshots/10.3.png)

**10.4.** DebianServer: log `status=sent` untuk pesan yang dikirim dari client-linux.

[![10.4](screenshots/10.4.png)](screenshots/10.4.png)

### Tugas 3: Roundcube Webmail

Roundcube berjalan di Apache2 dengan MariaDB. Pengujian dilakukan dari DebianOS (browser) dan client-linux (`curl`).

**11.1.** DebianServer: MariaDB 10.11.19 terpasang dan active (running).

[![11.1](screenshots/11.1.png)](screenshots/11.1.png)

**11.2.** DebianServer: basis data `roundcubemail` dan pengguna `roundcube@localhost` sudah dibuat.

[![11.2](screenshots/11.2.png)](screenshots/11.2.png)

**12.1.** DebianServer: dialog `dbconfig-common` pada instalasi Roundcube, dijawab No karena basis data dibuat manual.

[![12.1](screenshots/12.1.png)](screenshots/12.1.png)

**12.2.** DebianServer: tabel Roundcube berhasil diimpor dan Apache2 active (running).

[![12.2](screenshots/12.2.png)](screenshots/12.2.png)

**13.1.** DebianServer: ujung `config.inc.php` (`db_dsnw` dengan password disensor, `imap_host`, `smtp_host`) dan `php -l` tanpa error sintaks.

[![13.1](screenshots/13.1.png)](screenshots/13.1.png)

**14.1.** client-linux: `dig` menemukan `mail.gkn.co.id` dan `curl -I` ke `/roundcube/` menjawab `HTTP/1.1 200 OK`.

[![14.1](screenshots/14.1.png)](screenshots/14.1.png)

**14.2.** DebianOS: halaman login Roundcube Webmail di `http://mail.gkn.co.id/roundcube`.

[![14.2](screenshots/14.2.png)](screenshots/14.2.png)

**14.3.** DebianOS: Roundcube (login `staff2`) menulis email ke `staff1@gkn.co.id`.

[![14.3](screenshots/14.3.png)](screenshots/14.3.png)

**14.4.** DebianOS: Roundcube (login `staff1`) menerima email `Uji Webmail 1` dari `staff2`.

[![14.4](screenshots/14.4.png)](screenshots/14.4.png)

**14.5.** DebianServer: log `status=sent` untuk pengiriman lewat Roundcube.

[![14.5](screenshots/14.5.png)](screenshots/14.5.png)

### Tugas 4: Hardening (relay, TLS, SPF, DKIM, DMARC)

Relay dibatasi, Postfix dan Dovecot memakai TLS, lalu domain dilengkapi SPF, DKIM, dan DMARC.

**15.1.** DebianServer: `smtpd_relay_restrictions` dan `smtpd_recipient_restrictions` berisi `reject_unauth_destination`.

[![15.1](screenshots/15.1.png)](screenshots/15.1.png)

**15.2.** client-linux: tujuan eksternal ditolak `554 5.7.1 Relay access denied`, tujuan lokal `staff1` diterima (`mynetworks` sementara dipersempit).

[![15.2](screenshots/15.2.png)](screenshots/15.2.png)

**16.1.** DebianServer: pembuatan sertifikat self-signed `mail.gkn.co.id` (RSA 2048, SAN `DNS:mail.gkn.co.id`), kunci berizin 600.

[![16.1](screenshots/16.1.png)](screenshots/16.1.png)

**16.2.** DebianServer: parameter `smtpd_tls_*` dan blok layanan `submission` (port 587) pada `master.cf`.

[![16.2](screenshots/16.2.png)](screenshots/16.2.png)

**16.3.** DebianServer: konfigurasi SSL Dovecot (`ssl_cert`, `ssl_key`, `ssl_min_protocol = TLSv1.2`) dan hasil `postconf -M submission/inet`.

[![16.3](screenshots/16.3.png)](screenshots/16.3.png)

**16.4.** client-linux: `openssl s_client` STARTTLS SMTP pada port 25 dan 587 (TLSv1.3, `TLS_AES_256_GCM_SHA384`).

[![16.4](screenshots/16.4.png)](screenshots/16.4.png)

**16.5.** client-linux: `openssl s_client` STARTTLS IMAP pada port 143 dan IMAPS pada port 993 (TLSv1.3).

[![16.5](screenshots/16.5.png)](screenshots/16.5.png)

**16.6.** DebianServer: log Postfix `Anonymous TLS connection established` dari 192.168.10.50 pada `smtpd` dan `submission`.

[![16.6](screenshots/16.6.png)](screenshots/16.6.png)

**17.1.** DebianServer: zona dengan TXT SPF (serial 2026120402), `named-checkzone` OK, dan `dig TXT gkn.co.id` menjawab record SPF.

[![17.1](screenshots/17.1.png)](screenshots/17.1.png)

**18.1.** DebianServer: pasangan kunci DKIM (`mail.private` berizin 600) dan kunci publik pada `mail.txt`.

[![18.1](screenshots/18.1.png)](screenshots/18.1.png)

**18.2.** DebianServer: `opendkim.conf` beserta `key.table`, `signing.table`, dan `trusted.hosts`.

[![18.2](screenshots/18.2.png)](screenshots/18.2.png)

**18.3.** DebianServer: milter Postfix ke `inet:127.0.0.1:8891`, OpenDKIM active (running) dan port 8891 LISTEN.

[![18.3](screenshots/18.3.png)](screenshots/18.3.png)

**18.4.** DebianServer: TXT record `mail._domainkey` pada zona dan hasil `dig TXT mail._domainkey.gkn.co.id`.

[![18.4](screenshots/18.4.png)](screenshots/18.4.png)

**18.5.** DebianServer: `opendkim-testkey` memuat kunci privat dan memeriksa record `mail._domainkey.gkn.co.id`.

[![18.5](screenshots/18.5.png)](screenshots/18.5.png)

**19.1.** DebianServer: isi akhir `db.gkn.co.id` (serial 2026120404) berisi SPF, DKIM, dan DMARC.

[![19.1](screenshots/19.1.png)](screenshots/19.1.png)

**19.2.** DebianServer: `dig TXT` untuk SPF, DKIM, dan DMARC.

[![19.2](screenshots/19.2.png)](screenshots/19.2.png)

**20.1.** DebianOS: Roundcube menulis `Uji DKIM 2` dengan pengirim `staff1 <staff1@gkn.co.id>`.

[![20.1](screenshots/20.1.png)](screenshots/20.1.png)

**20.2.** DebianOS: Inbox `staff2` menerima `Uji DKIM 2 ke staff2@gkn.co.id` dari `staff1`.

[![20.2](screenshots/20.2.png)](screenshots/20.2.png)

**20.3.** DebianServer: header `DKIM-Signature` (`d=gkn.co.id`, `s=mail`) pada pesan `staff2` dan log `DKIM-Signature field added`.

[![20.3](screenshots/20.3.png)](screenshots/20.3.png)

**21.1.** DebianServer: log pengantaran lokal berstatus `sent` (`dsn=2.0.0`).

[![21.1](screenshots/21.1.png)](screenshots/21.1.png)

**21.2.** DebianServer: penolakan relay (`NOQUEUE: reject`), pesan ke `uji@example.com` berstatus `bounced` (`dsn=5.1.0`, nullMX), dan antrean kosong.

[![21.2](screenshots/21.2.png)](screenshots/21.2.png)

### Kendala nyata

Bukti dari kendala yang benar-benar terjadi. Penjelasannya ada di tabel setelah bagian ini.

**T.1.** DebianServer: `named.conf.options` sebelum diperbaiki, forwarder masih `10.0.2.3` dan `dnssec-validation auto`.

[![T.1](screenshots/T.1.png)](screenshots/T.1.png)

**T.2.** DebianOS: `dig MX` menjawab tetapi `dig deb.debian.org +short` kosong, DNS lokal belum meneruskan nama internet.

[![T.2](screenshots/T.2.png)](screenshots/T.2.png)

**T.3.** DebianServer: forwarder diganti ke `8.8.8.8` dan `1.1.1.1` lewat `sed` lalu BIND9 dijalankan ulang.

[![T.3](screenshots/T.3.png)](screenshots/T.3.png)

**T.4.** DebianOS: Roundcube memakai pengirim `staff1 <staff1@localhost>`, bukan `@gkn.co.id`.

[![T.4](screenshots/T.4.png)](screenshots/T.4.png)

**T.5.** DebianServer: OpenDKIM mencatat `no signing table match for staff1@localhost` dan `no signature data`.

[![T.5](screenshots/T.5.png)](screenshots/T.5.png)

**T.6.** DebianServer: perbaikan dengan `mail_domain = gkn.co.id` pada Roundcube dan `UPDATE` tabel `identities`.

[![T.6](screenshots/T.6.png)](screenshots/T.6.png)

**T.7.** DebianServer: log sebelum dan sesudah perbaikan, dari `no signing table match` menjadi `DKIM-Signature field added`.

[![T.7](screenshots/T.7.png)](screenshots/T.7.png)

**T.8.** DebianServer: tabel `identities` berisi `staff1@gkn.co.id` dan `staff2@gkn.co.id`, serta `mail_domain` terpasang.

[![T.8](screenshots/T.8.png)](screenshots/T.8.png)

## Kendala nyata dan penanganannya

| Kendala | Penyebab | Penanganan |
| --- | --- | --- |
| `dig deb.debian.org +short` kosong di klien, padahal `dig MX gkn.co.id` berhasil ([T.2](screenshots/T.2.png)) | BIND lokal belum meneruskan nama internet. Forwarder masih `10.0.2.3` dengan `dnssec-validation auto` ([T.1](screenshots/T.1.png)). Dari klien, `10.0.2.3` dan `8.8.8.8` sama-sama menjawab, jadi penyebab persisnya tidak dipisahkan | Forwarder diganti `8.8.8.8` dan `1.1.1.1`, DNSSEC dimatikan khusus lab, BIND dijalankan ulang ([T.3](screenshots/T.3.png), [2.1](screenshots/2.1.png)) |
| `enp0s8` berstatus DOWN setelah `ifdown`/`ifup` dengan pesan `RTNETLINK answers: Cannot assign requested address` | Kemungkinan interface masih membawa alamat lama (.15) saat konfigurasi diganti ke .25, sehingga `ifup` menolak karena dianggap sudah terkonfigurasi | `ip addr flush dev enp0s8`, `ifdown --force`, `ifup`, lalu `ip link set dev enp0s8 up`. Hasil akhir di [1.1](screenshots/1.1.png) |
| Header `DKIM-Signature` tidak muncul, log OpenDKIM memuat `no signing table match for 'staff1@localhost'` ([T.5](screenshots/T.5.png)) | Roundcube memakai host IMAP `localhost` sebagai domain pengirim ([T.4](screenshots/T.4.png)), sedangkan `signing.table` hanya memuat `*@gkn.co.id` | Tambah `$config['mail_domain'] = 'gkn.co.id';` dan perbarui tabel `identities` ([T.6](screenshots/T.6.png), [T.8](screenshots/T.8.png)). Setelah itu log berubah menjadi `DKIM-Signature field added` ([T.7](screenshots/T.7.png), [20.3](screenshots/20.3.png)) |
| `adduser` menolak password dengan `BAD PASSWORD` ([9.1](screenshots/9.1.png)) | Password terlalu pendek atau memuat nama pengguna | Ulangi dengan password yang lebih panjang. Peringatan ini hanya saran, bukan galat fatal |

Catatan teknis: contoh di lembar tugas memakai opsi `default_host`, `smtp_server`, dan `smtp_port` pada Roundcube. Pada Roundcube 1.6 (versi di Debian 12) opsi itu diganti `imap_host` dan `smtp_host` dengan port ditulis di dalam nilainya, jadi lab ini memakai nama yang baru ([13.1](screenshots/13.1.png)).

## Batasan lab

- SPF, DKIM, dan DMARC dinilai oleh server penerima. Lab ini hanya menerbitkan record dan menandatangani surat keluar, jadi bukti yang ada berupa isi record ([19.2](screenshots/19.2.png)) dan header `DKIM-Signature` ([20.3](screenshots/20.3.png)), bukan hasil `pass` dari penerima eksternal.
- Kebijakan DMARC `p=reject` dipasang langsung demi latihan. Di praktik nyata kebijakan biasanya dinaikkan bertahap dari `none` ke `quarantine` lalu `reject`.
- IP 192.168.10.25 di record SPF adalah IP privat, tidak bermakna di internet publik.
- Sertifikat TLS bersifat self-signed, jadi `openssl s_client` menampilkan `Verification error: self-signed certificate` ([16.4](screenshots/16.4.png)).

## Struktur repo

```
mail-server-postfix-dovecot-lab/
├── README.md      versi Indonesia
├── README.en.md   versi Inggris
├── .gitignore
├── screenshots/   bukti per langkah (1.1.png, 1.2.png, ...)
├── scripts/       perintah lab dalam bentuk skrip (tanpa password)
├── configs/       konfigurasi per VM (server/, client/)
└── docs/          topologi (Mermaid)
```

## Catatan keamanan

- Password tidak disimpan di repo. `config.inc.php` memakai placeholder `GANTI_PASSWORD`, password database dibaca lewat prompt.
- Kunci privat DKIM (`mail.private`), kunci TLS, dan sertifikat tidak disertakan dan diabaikan oleh `.gitignore`. Kunci publik DKIM ada di zona DNS karena memang bersifat publik.
- Domain `gkn.co.id` dan IP 192.168.10.0/24 bersifat fiktif dan privat.
- Jangan memakai konfigurasi ini apa adanya di produksi. `milter_default_action = accept`, DNSSEC yang dimatikan, dan sertifikat self-signed hanya cocok untuk lab.

## Referensi

- Postfix, [SASL Howto](http://www.postfix.org/SASL_README.html), [TLS Support](http://www.postfix.org/TLS_README.html), [Anti-UCE Controls](http://www.postfix.org/SMTPD_ACCESS_README.html), [Milter Support](http://www.postfix.org/MILTER_README.html)
- Dovecot, [Postfix and Dovecot SASL](https://doc.dovecot.org/2.3/configuration_manual/howto/postfix_and_dovecot_sasl/), [Mailbox Formats](https://doc.dovecot.org/2.3/admin_manual/mailbox_formats/)
- Roundcube, [Release 1.6.0](https://github.com/roundcube/roundcubemail/releases/tag/1.6.0)
- Google, [Email sender guidelines](https://support.google.com/mail/answer/81126)
- Spamhaus, [ZEN](https://www.spamhaus.org/zen/)
- RFC 5321 [SMTP](https://www.rfc-editor.org/rfc/rfc5321), RFC 3207 [STARTTLS](https://www.rfc-editor.org/rfc/rfc3207), RFC 6409 [Message Submission](https://www.rfc-editor.org/rfc/rfc6409), RFC 8314 [TLS for Email](https://www.rfc-editor.org/rfc/rfc8314)
- RFC 7208 [SPF](https://www.rfc-editor.org/rfc/rfc7208), RFC 6376 [DKIM](https://www.rfc-editor.org/rfc/rfc6376), RFC 9989 [DMARC](https://www.rfc-editor.org/rfc/rfc9989), RFC 9990 [DMARC Aggregate Reporting](https://www.rfc-editor.org/rfc/rfc9990)
- RFC 1035 [Domain Names](https://www.rfc-editor.org/rfc/rfc1035), RFC 2505 [Anti-Spam Recommendations for SMTP MTAs](https://www.rfc-editor.org/rfc/rfc2505)
- Durumeric dkk., [Neither Snow Nor Rain Nor MITM](https://doi.org/10.1145/2815675.2815695), ACM IMC 2015
