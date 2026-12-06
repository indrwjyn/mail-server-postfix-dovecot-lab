# Topologi

🇮🇩 Bahasa Indonesia | 🇬🇧 English (diagram sama, keterangan ganda)

## Jaringan lab / Lab network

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

| VM / VM | Hostname | IP | Peran / Role |
| --- | --- | --- | --- |
| DebianServer | `mail.gkn.co.id` | 192.168.10.25 | DNS, MTA, IMAP/POP3, webmail, DKIM |
| client-linux | `client-linux` | 192.168.10.50 | Klien CLI / CLI client |
| DebianOS | `client-pc` | 192.168.10.60 | Klien GUI / GUI client |

Setiap VM memakai Adapter 1 (NAT) untuk mengunduh paket dan Adapter 2 (Internal Network `sinergi-lab`) untuk jaringan lab.
Each VM uses Adapter 1 (NAT) to download packages and Adapter 2 (Internal Network `sinergi-lab`) for the lab network.

## Alur surat / Mail flow

```mermaid
flowchart LR
  RC["Roundcube<br/>Apache2 + PHP"] -->|"SMTP localhost:25"| PF["Postfix"]
  PF -->|"milter 127.0.0.1:8891"| DK["OpenDKIM<br/>(menandatangani / signs)"]
  PF -->|"pengantaran lokal / local delivery"| MD[("Maildir<br/>~/Maildir")]
  DV["Dovecot<br/>IMAP 143/993, POP3 110/995"] --> MD
  RC -->|"IMAP localhost:143"| DV
  PF -.->|"SASL socket private/auth"| DV
  DB[("MariaDB<br/>roundcubemail")] --- RC
```
