# Konfigurasi

Folder ini berisi konfigurasi dan output verifikasi, per VM. Password dan kunci privat tidak disertakan.

- `server/` : DebianServer (`mail.gkn.co.id`, 192.168.10.25). Hasil `postconf -n` dan `doveconf -n`, zona BIND, konfigurasi OpenDKIM, blok `submission`, dan tambahan konfigurasi Roundcube (password diganti `GANTI_PASSWORD`).
- `client/client-linux/` : klien CLI (192.168.10.50). Pengaturan interface dan resolver.
- `client/debianos/` : klien GUI (`client-pc`, 192.168.10.60). Profil NetworkManager dan resolver.

Berkas `client/` disusun dari perintah yang dijalankan di lab dan diverifikasi lewat screenshot K.1 dan K.2.
