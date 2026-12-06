[🇮🇩 Bahasa Indonesia](README.md) | 🇬🇧 English

# Mail Server Lab: Postfix, Dovecot, Roundcube, and SPF/DKIM/DMARC (Debian 12)

Documentation of a mail server lab on VirtualBox: DNS with BIND9, Postfix, Dovecot, Roundcube, TLS, SPF, DKIM, and DMARC. This is a lab in a virtual environment for learning, not a production configuration. Every password in this repo has been replaced with a placeholder and screenshots that would show a password have been masked.

## Simulated problem

PT Global Komunikasi Nusantara (fictional) used a third-party email service that was inflexible and had quota limits. Management asked for an in-house, open-source mail server for the `gkn.co.id` domain. It has to be secure and encrypted, offer a webmail that non-technical staff can use, and protect the domain's reputation so staff email is not treated as spam by public mail providers. This lab builds all of it from scratch on Debian 12.

## Topology

```mermaid
flowchart LR
  NET(("Internet<br/>via VirtualBox NAT"))
  subgraph LAB["Internal Network sinergi-lab : 192.168.10.0/24"]
    MAIL["DebianServer - mail.gkn.co.id<br/>192.168.10.25<br/>BIND9, Postfix, Dovecot, MariaDB,<br/>Apache2, Roundcube, OpenDKIM"]
    CLI["client-linux - 192.168.10.50<br/>CLI client: dig, telnet, openssl, curl"]
    GUI["DebianOS (client-pc) - 192.168.10.60<br/>XFCE GUI client: Firefox for Roundcube"]
  end
  CLI -->|"DNS, SMTP, IMAP"| MAIL
  GUI -->|"DNS, HTTP Roundcube"| MAIL
  MAIL -.->|"Adapter 1 NAT (apt)"| NET
```

The mail flow and an extra diagram are in [docs/topologi.md](docs/topologi.md).

| VM | OS | IP | Role |
| --- | --- | --- | --- |
| DebianServer | Debian 12 (no desktop) | 192.168.10.25 | DNS (BIND9), MTA (Postfix), IMAP/POP3 (Dovecot), webmail (Roundcube), DKIM (OpenDKIM) |
| client-linux | Debian 12 (no desktop) | 192.168.10.50 | CLI client for `dig`, `telnet`, `openssl s_client`, `curl` |
| DebianOS | Debian 12 XFCE | 192.168.10.60 | GUI client, opens Roundcube in Firefox |

Domain: `gkn.co.id` (fictional, served by a local BIND9). Mail server hostname: `mail.gkn.co.id`.

Each VM uses Adapter 1 (NAT) to download packages and Adapter 2 (Internal Network `sinergi-lab`) for the lab network. Details are in [L.2](screenshots/L.2.png), [L.3](screenshots/L.3.png), and [L.4](screenshots/L.4.png).

Versions from the Debian 12 repositories: BIND 9.18.49, Postfix 3.7.11, Dovecot 2.3.19.1, MariaDB 10.11.19, Roundcube 1.6.5, OpenDKIM 2.11.0.

## What the lab covers

1. **DNS.** Forward and reverse zones for `gkn.co.id`, tested with `dig MX`, `dig -x`, and `dig A` (figures 1.x to 4.x, K.1, K.2).
2. **Postfix and Dovecot.** Maildir, SASL authentication through a Dovecot socket, test accounts `staff1` and `staff2`, and tests with `mail`, `doveadm`, and `telnet` (figures 5.x to 10.x).
3. **Roundcube.** MariaDB, Apache2, and Roundcube 1.6 configuration, tested from a browser (figures 11.x to 14.x).
4. **Hardening.** Open relay prevention, TLS (STARTTLS and IMAPS), SPF, DKIM, DMARC, and log analysis (figures 15.x to 21.x).

## Results summary

- DNS is consistent: the MX points to `mail.gkn.co.id` and the PTR of 192.168.10.25 returns the same name ([4.2](screenshots/4.2.png)).
- Mail between `staff1` and `staff2` is delivered through the CLI, telnet from client-linux, and Roundcube ([10.2](screenshots/10.2.png), [10.4](screenshots/10.4.png), [14.4](screenshots/14.4.png)).
- Relaying to an external domain is rejected with `554 5.7.1 Relay access denied` while local recipients are still accepted ([15.2](screenshots/15.2.png)).
- TLS 1.3 is active on SMTP ports 25 and 587 and IMAP ports 143 and 993 ([16.4](screenshots/16.4.png), [16.5](screenshots/16.5.png), [16.6](screenshots/16.6.png)).
- SPF, DKIM, and DMARC records are published in DNS ([19.2](screenshots/19.2.png)) and outgoing mail from Roundcube carries a `DKIM-Signature` header ([20.3](screenshots/20.3.png)).
- The logs show `sent` for local mail and `bounced` for a destination that refuses mail ([21.1](screenshots/21.1.png), [21.2](screenshots/21.2.png)).

## Evidence step by step

All screenshots are shown in lab order. The original files are in the [screenshots](screenshots) folder.

### Lab preparation

Three VMs are used: DebianServer as the mail server, client-linux as the CLI client, and DebianOS as the GUI client. The topology diagram (L.1) is in the Topology section above.

**L.2.** VirtualBox: DebianServer (Debian 12, 1024 MB) with Adapter 1 NAT and Adapter 2 Internal Network `sinergi-lab`.

[![L.2](screenshots/L.2.png)](screenshots/L.2.png)

**L.3.** VirtualBox: client-linux (Debian 12, 1024 MB) with the same network setup as the server.

[![L.3](screenshots/L.3.png)](screenshots/L.3.png)

**L.4.** VirtualBox: DebianOS (Debian 12 XFCE, 2048 MB), the GUI client used to open Roundcube.

[![L.4](screenshots/L.4.png)](screenshots/L.4.png)

### Task 1: DNS (A, MX, PTR)

BIND9 is the authoritative DNS for `gkn.co.id` with A, MX, and PTR records. The clients point to this DNS server.

**1.1.** DebianServer: hostname `mail.gkn.co.id`, Debian 12 (kernel 6.1.0-56), and IP 192.168.10.25/24 on `enp0s8`.

[![1.1](screenshots/1.1.png)](screenshots/1.1.png)

**1.2.** DebianServer: BIND9 (version 9.18.49) and rsyslog installed, `named` and `rsyslog` services are active.

[![1.2](screenshots/1.2.png)](screenshots/1.2.png)

**2.1.** DebianServer: `named.conf.options` (forwarders 8.8.8.8 and 1.1.1.1, DNSSEC off) and `named.conf.local` (forward and reverse zones).

[![2.1](screenshots/2.1.png)](screenshots/2.1.png)

**2.2.** DebianServer: `db.gkn.co.id` with the SOA, NS, MX, and A records.

[![2.2](screenshots/2.2.png)](screenshots/2.2.png)

**3.1.** DebianServer: `db.192.168.10` with the PTR 25 record pointing to `mail.gkn.co.id`.

[![3.1](screenshots/3.1.png)](screenshots/3.1.png)

**4.1.** DebianServer: `named-checkzone` returns OK for both zones and the BIND9 service is active (running).

[![4.1](screenshots/4.1.png)](screenshots/4.1.png)

**4.2.** DebianServer: `dig MX`, `dig -x`, and `dig A` answer `10 mail.gkn.co.id.`, `mail.gkn.co.id.`, and `192.168.10.25`.

[![4.2](screenshots/4.2.png)](screenshots/4.2.png)

**K.1.** client-linux: IP 192.168.10.50, resolver 192.168.10.25, and `dig MX gkn.co.id` succeeds.

[![K.1](screenshots/K.1.png)](screenshots/K.1.png)

**K.2.** DebianOS (client-pc): IP 192.168.10.60, resolver 192.168.10.25, and `dig MX gkn.co.id` succeeds.

[![K.2](screenshots/K.2.png)](screenshots/K.2.png)

### Task 2: Postfix and Dovecot

Postfix accepts mail and stores it in Maildir. Dovecot serves IMAP and POP3 and provides SASL authentication for Postfix.

**5.1.** DebianServer: Postfix Configuration dialog with the system mail name set to `gkn.co.id`.

[![5.1](screenshots/5.1.png)](screenshots/5.1.png)

**5.2.** DebianServer: Postfix 3.7.11 and Dovecot 2.3.19.1 installed.

[![5.2](screenshots/5.2.png)](screenshots/5.2.png)

**6.1.** DebianServer: main Postfix parameters (`myhostname`, `mydomain`, `myorigin`, `mydestination`, `home_mailbox`, `mynetworks`).

[![6.1](screenshots/6.1.png)](screenshots/6.1.png)

**7.1.** DebianServer: Dovecot uses `mail_location = maildir:~/Maildir` with `disable_plaintext_auth` and `auth_mechanisms`.

[![7.1](screenshots/7.1.png)](screenshots/7.1.png)

**7.2.** DebianServer: `service auth` block with the `/var/spool/postfix/private/auth` socket for Postfix SASL.

[![7.2](screenshots/7.2.png)](screenshots/7.2.png)

**8.1.** DebianServer: `smtpd_sasl_*` and `smtpd_tls_auth_only` parameters in Postfix.

[![8.1](screenshots/8.1.png)](screenshots/8.1.png)

**9.1.** DebianServer: `adduser` for `staff1` and `staff2` (passwords are not echoed).

[![9.1](screenshots/9.1.png)](screenshots/9.1.png)

**9.2.** DebianServer: Maildir structure (`cur`, `new`, `tmp`) for `staff1` and `staff2`.

[![9.2](screenshots/9.2.png)](screenshots/9.2.png)

**10.1.** DebianServer: Postfix and Dovecot are running, ports 25, 110, 143, 993, and 995 are LISTENing.

[![10.1](screenshots/10.1.png)](screenshots/10.1.png)

**10.2.** DebianServer: `status=sent` log line, a new file in `Maildir/new`, and a successful `doveadm auth test staff1`.

[![10.2](screenshots/10.2.png)](screenshots/10.2.png)

**10.3.** client-linux: manual SMTP session through `telnet mail.gkn.co.id 25` up to `250 2.0.0 Ok: queued`.

[![10.3](screenshots/10.3.png)](screenshots/10.3.png)

**10.4.** DebianServer: `status=sent` log line for the message sent from client-linux.

[![10.4](screenshots/10.4.png)](screenshots/10.4.png)

### Task 3: Roundcube Webmail

Roundcube runs on Apache2 with MariaDB. Testing is done from DebianOS (browser) and client-linux (`curl`).

**11.1.** DebianServer: MariaDB 10.11.19 installed and active (running).

[![11.1](screenshots/11.1.png)](screenshots/11.1.png)

**11.2.** DebianServer: the `roundcubemail` database and the `roundcube@localhost` user were created.

[![11.2](screenshots/11.2.png)](screenshots/11.2.png)

**12.1.** DebianServer: `dbconfig-common` dialog during the Roundcube install, answered No because the database was created manually.

[![12.1](screenshots/12.1.png)](screenshots/12.1.png)

**12.2.** DebianServer: Roundcube tables imported successfully and Apache2 is active (running).

[![12.2](screenshots/12.2.png)](screenshots/12.2.png)

**13.1.** DebianServer: end of `config.inc.php` (`db_dsnw` with the password masked, `imap_host`, `smtp_host`) and `php -l` with no syntax errors.

[![13.1](screenshots/13.1.png)](screenshots/13.1.png)

**14.1.** client-linux: `dig` resolves `mail.gkn.co.id` and `curl -I` to `/roundcube/` returns `HTTP/1.1 200 OK`.

[![14.1](screenshots/14.1.png)](screenshots/14.1.png)

**14.2.** DebianOS: Roundcube Webmail login page at `http://mail.gkn.co.id/roundcube`.

[![14.2](screenshots/14.2.png)](screenshots/14.2.png)

**14.3.** DebianOS: Roundcube (logged in as `staff2`) composing an email to `staff1@gkn.co.id`.

[![14.3](screenshots/14.3.png)](screenshots/14.3.png)

**14.4.** DebianOS: Roundcube (logged in as `staff1`) receiving the `Uji Webmail 1` email from `staff2`.

[![14.4](screenshots/14.4.png)](screenshots/14.4.png)

**14.5.** DebianServer: `status=sent` log line for the delivery made through Roundcube.

[![14.5](screenshots/14.5.png)](screenshots/14.5.png)

### Task 4: Hardening (relay, TLS, SPF, DKIM, DMARC)

Relaying is restricted, Postfix and Dovecot use TLS, and the domain gets SPF, DKIM, and DMARC.

**15.1.** DebianServer: `smtpd_relay_restrictions` and `smtpd_recipient_restrictions` include `reject_unauth_destination`.

[![15.1](screenshots/15.1.png)](screenshots/15.1.png)

**15.2.** client-linux: the external recipient is rejected with `554 5.7.1 Relay access denied` while the local `staff1` is accepted (`mynetworks` temporarily narrowed).

[![15.2](screenshots/15.2.png)](screenshots/15.2.png)

**16.1.** DebianServer: creating the self-signed `mail.gkn.co.id` certificate (RSA 2048, SAN `DNS:mail.gkn.co.id`), key file mode 600.

[![16.1](screenshots/16.1.png)](screenshots/16.1.png)

**16.2.** DebianServer: `smtpd_tls_*` parameters and the `submission` service block (port 587) in `master.cf`.

[![16.2](screenshots/16.2.png)](screenshots/16.2.png)

**16.3.** DebianServer: Dovecot SSL settings (`ssl_cert`, `ssl_key`, `ssl_min_protocol = TLSv1.2`) and the `postconf -M submission/inet` output.

[![16.3](screenshots/16.3.png)](screenshots/16.3.png)

**16.4.** client-linux: `openssl s_client` STARTTLS SMTP on ports 25 and 587 (TLSv1.3, `TLS_AES_256_GCM_SHA384`).

[![16.4](screenshots/16.4.png)](screenshots/16.4.png)

**16.5.** client-linux: `openssl s_client` STARTTLS IMAP on port 143 and IMAPS on port 993 (TLSv1.3).

[![16.5](screenshots/16.5.png)](screenshots/16.5.png)

**16.6.** DebianServer: Postfix log `Anonymous TLS connection established` from 192.168.10.50 on `smtpd` and `submission`.

[![16.6](screenshots/16.6.png)](screenshots/16.6.png)

**17.1.** DebianServer: the zone with the SPF TXT record (serial 2026120402), `named-checkzone` OK, and `dig TXT gkn.co.id` returning the SPF record.

[![17.1](screenshots/17.1.png)](screenshots/17.1.png)

**18.1.** DebianServer: the DKIM key pair (`mail.private` mode 600) and the public key in `mail.txt`.

[![18.1](screenshots/18.1.png)](screenshots/18.1.png)

**18.2.** DebianServer: `opendkim.conf` with `key.table`, `signing.table`, and `trusted.hosts`.

[![18.2](screenshots/18.2.png)](screenshots/18.2.png)

**18.3.** DebianServer: Postfix milter pointing to `inet:127.0.0.1:8891`, OpenDKIM active (running), and port 8891 LISTENing.

[![18.3](screenshots/18.3.png)](screenshots/18.3.png)

**18.4.** DebianServer: the `mail._domainkey` TXT record in the zone and the `dig TXT mail._domainkey.gkn.co.id` result.

[![18.4](screenshots/18.4.png)](screenshots/18.4.png)

**18.5.** DebianServer: `opendkim-testkey` loading the private key and checking the `mail._domainkey.gkn.co.id` record.

[![18.5](screenshots/18.5.png)](screenshots/18.5.png)

**19.1.** DebianServer: final `db.gkn.co.id` (serial 2026120404) with SPF, DKIM, and DMARC.

[![19.1](screenshots/19.1.png)](screenshots/19.1.png)

**19.2.** DebianServer: `dig TXT` results for SPF, DKIM, and DMARC.

[![19.2](screenshots/19.2.png)](screenshots/19.2.png)

**20.1.** DebianOS: Roundcube composing `Uji DKIM 2` with the sender `staff1 <staff1@gkn.co.id>`.

[![20.1](screenshots/20.1.png)](screenshots/20.1.png)

**20.2.** DebianOS: the `staff2` inbox receiving `Uji DKIM 2 ke staff2@gkn.co.id` from `staff1`.

[![20.2](screenshots/20.2.png)](screenshots/20.2.png)

**20.3.** DebianServer: the `DKIM-Signature` header (`d=gkn.co.id`, `s=mail`) on the `staff2` message and the `DKIM-Signature field added` log line.

[![20.3](screenshots/20.3.png)](screenshots/20.3.png)

**21.1.** DebianServer: local delivery log lines with `sent` status (`dsn=2.0.0`).

[![21.1](screenshots/21.1.png)](screenshots/21.1.png)

**21.2.** DebianServer: the relay rejection (`NOQUEUE: reject`), the message to `uji@example.com` with `bounced` status (`dsn=5.1.0`, nullMX), and the empty queue.

[![21.2](screenshots/21.2.png)](screenshots/21.2.png)

### Real issues

Evidence of issues that actually happened. The explanation is in the table after this section.

**T.1.** DebianServer: `named.conf.options` before the fix, forwarder still `10.0.2.3` with `dnssec-validation auto`.

[![T.1](screenshots/T.1.png)](screenshots/T.1.png)

**T.2.** DebianOS: `dig MX` answers but `dig deb.debian.org +short` is empty, so the local DNS was not forwarding internet names.

[![T.2](screenshots/T.2.png)](screenshots/T.2.png)

**T.3.** DebianServer: the forwarder was changed to `8.8.8.8` and `1.1.1.1` with `sed` and BIND9 was restarted.

[![T.3](screenshots/T.3.png)](screenshots/T.3.png)

**T.4.** DebianOS: Roundcube used the sender `staff1 <staff1@localhost>` instead of `@gkn.co.id`.

[![T.4](screenshots/T.4.png)](screenshots/T.4.png)

**T.5.** DebianServer: OpenDKIM logged `no signing table match for staff1@localhost` and `no signature data`.

[![T.5](screenshots/T.5.png)](screenshots/T.5.png)

**T.6.** DebianServer: the fix with `mail_domain = gkn.co.id` in Roundcube and an `UPDATE` on the `identities` table.

[![T.6](screenshots/T.6.png)](screenshots/T.6.png)

**T.7.** DebianServer: log lines before and after the fix, from `no signing table match` to `DKIM-Signature field added`.

[![T.7](screenshots/T.7.png)](screenshots/T.7.png)

**T.8.** DebianServer: the `identities` table now holds `staff1@gkn.co.id` and `staff2@gkn.co.id`, and `mail_domain` is set.

[![T.8](screenshots/T.8.png)](screenshots/T.8.png)

## Real issues and how they were handled

| Issue | Cause | Fix |
| --- | --- | --- |
| `dig deb.debian.org +short` is empty on the client while `dig MX gkn.co.id` works ([T.2](screenshots/T.2.png)) | The local BIND was not forwarding internet names. The forwarder was still `10.0.2.3` with `dnssec-validation auto` ([T.1](screenshots/T.1.png)). From the client both `10.0.2.3` and `8.8.8.8` answered, so the exact cause was not isolated | The forwarder was changed to `8.8.8.8` and `1.1.1.1`, DNSSEC was turned off for the lab, and BIND was restarted ([T.3](screenshots/T.3.png), [2.1](screenshots/2.1.png)) |
| `enp0s8` stayed DOWN after `ifdown`/`ifup` with `RTNETLINK answers: Cannot assign requested address` | Probably the interface still carried the old address (.15) when the configuration was changed to .25, so `ifup` refused because it considered the interface already configured | `ip addr flush dev enp0s8`, `ifdown --force`, `ifup`, then `ip link set dev enp0s8 up`. The final state is in [1.1](screenshots/1.1.png) |
| The `DKIM-Signature` header was missing and the OpenDKIM log said `no signing table match for 'staff1@localhost'` ([T.5](screenshots/T.5.png)) | Roundcube used the IMAP host `localhost` as the sender domain ([T.4](screenshots/T.4.png)) while `signing.table` only contains `*@gkn.co.id` | Added `$config['mail_domain'] = 'gkn.co.id';` and updated the `identities` table ([T.6](screenshots/T.6.png), [T.8](screenshots/T.8.png)). The log then changed to `DKIM-Signature field added` ([T.7](screenshots/T.7.png), [20.3](screenshots/20.3.png)) |
| `adduser` rejected a password with `BAD PASSWORD` ([9.1](screenshots/9.1.png)) | The password was too short or contained the username | Retry with a longer password. The warning is advice, not a fatal error |

Technical note: the lab sheet's example uses the Roundcube options `default_host`, `smtp_server`, and `smtp_port`. In Roundcube 1.6 (the version in Debian 12) they were replaced by `imap_host` and `smtp_host` with the port written inside the value, so this lab uses the new names ([13.1](screenshots/13.1.png)).

## Lab limitations

- SPF, DKIM, and DMARC are evaluated by the receiving server. This lab only publishes the records and signs outgoing mail, so the evidence is the record contents ([19.2](screenshots/19.2.png)) and the `DKIM-Signature` header ([20.3](screenshots/20.3.png)), not a `pass` result from an external receiver.
- The DMARC policy `p=reject` was set right away for practice. In real deployments the policy is normally raised gradually from `none` to `quarantine` and then `reject`.
- 192.168.10.25 in the SPF record is a private IP and has no meaning on the public internet.
- The TLS certificate is self-signed, so `openssl s_client` prints `Verification error: self-signed certificate` ([16.4](screenshots/16.4.png)).

## Repository structure

```
mail-server-postfix-dovecot-lab/
├── README.md      Indonesian version
├── README.en.md   English version
├── .gitignore
├── screenshots/   evidence per step (1.1.png, 1.2.png, ...)
├── scripts/       lab commands as scripts (no passwords)
├── configs/       configuration per VM (server/, client/)
└── docs/          topology (Mermaid)
```

## Security notes

- No password is stored in the repo. `config.inc.php` uses the `GANTI_PASSWORD` placeholder and the database password is read from a prompt.
- The DKIM private key (`mail.private`), the TLS key, and certificates are not included and are ignored by `.gitignore`. The DKIM public key is in the DNS zone because it is public by design.
- The domain `gkn.co.id` and the 192.168.10.0/24 network are fictional and private.
- Do not use this configuration as is in production. `milter_default_action = accept`, the disabled DNSSEC, and the self-signed certificate only suit a lab.

## References

- Postfix, [SASL Howto](http://www.postfix.org/SASL_README.html), [TLS Support](http://www.postfix.org/TLS_README.html), [Anti-UCE Controls](http://www.postfix.org/SMTPD_ACCESS_README.html), [Milter Support](http://www.postfix.org/MILTER_README.html)
- Dovecot, [Postfix and Dovecot SASL](https://doc.dovecot.org/2.3/configuration_manual/howto/postfix_and_dovecot_sasl/), [Mailbox Formats](https://doc.dovecot.org/2.3/admin_manual/mailbox_formats/)
- Roundcube, [Release 1.6.0](https://github.com/roundcube/roundcubemail/releases/tag/1.6.0)
- Google, [Email sender guidelines](https://support.google.com/mail/answer/81126)
- Spamhaus, [ZEN](https://www.spamhaus.org/zen/)
- RFC 5321 [SMTP](https://www.rfc-editor.org/rfc/rfc5321), RFC 3207 [STARTTLS](https://www.rfc-editor.org/rfc/rfc3207), RFC 6409 [Message Submission](https://www.rfc-editor.org/rfc/rfc6409), RFC 8314 [TLS for Email](https://www.rfc-editor.org/rfc/rfc8314)
- RFC 7208 [SPF](https://www.rfc-editor.org/rfc/rfc7208), RFC 6376 [DKIM](https://www.rfc-editor.org/rfc/rfc6376), RFC 9989 [DMARC](https://www.rfc-editor.org/rfc/rfc9989), RFC 9990 [DMARC Aggregate Reporting](https://www.rfc-editor.org/rfc/rfc9990)
- RFC 1035 [Domain Names](https://www.rfc-editor.org/rfc/rfc1035), RFC 2505 [Anti-Spam Recommendations for SMTP MTAs](https://www.rfc-editor.org/rfc/rfc2505)
- Durumeric et al., [Neither Snow Nor Rain Nor MITM](https://doi.org/10.1145/2815675.2815695), ACM IMC 2015
