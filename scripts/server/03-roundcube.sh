#!/usr/bin/env bash
# DebianServer - Langkah 11 sampai 13: MariaDB, Apache2, Roundcube

# --- Langkah 11
apt install -y mariadb-server
read -rs DBPASS       # ketik password database (huruf dan angka saja), tidak tampil
mysql -u root -e "CREATE DATABASE roundcubemail CHARACTER SET utf8 COLLATE utf8_general_ci;"
mysql -u root -e "CREATE USER 'roundcube'@'localhost' IDENTIFIED BY '$DBPASS';"
mysql -u root -e "GRANT ALL PRIVILEGES ON roundcubemail.* TO 'roundcube'@'localhost'; FLUSH PRIVILEGES;"

# --- Langkah 12 (dialog dbconfig-common: jawab No)
ss -tlnp | grep ':80 '              # port 80 harus bebas
apt install -y apache2 libapache2-mod-php
apt install -y roundcube roundcube-core roundcube-mysql roundcube-plugins
MYSQL_PWD="$DBPASS" mysql -u roundcube roundcubemail < /usr/share/roundcube/SQL/mysql.initial.sql
a2enconf roundcube
systemctl reload apache2

# --- Langkah 13: Roundcube 1.6 memakai imap_host dan smtp_host
printf "\$config['db_dsnw'] = 'mysql://roundcube:%s@localhost/roundcubemail';\n" "$DBPASS" >> /etc/roundcube/config.inc.php
cat >> /etc/roundcube/config.inc.php <<'EOF'
$config['imap_host'] = 'localhost:143';
$config['smtp_host'] = 'localhost:25';
$config['smtp_user'] = '';
$config['smtp_pass'] = '';
EOF
php -l /etc/roundcube/config.inc.php
systemctl reload apache2

# --- Perbaikan DKIM nanti (Langkah 20): alamat From memakai @localhost
cat >> /etc/roundcube/config.inc.php <<'EOF'
$config['mail_domain'] = 'gkn.co.id';
EOF
mysql -u root -e "UPDATE roundcubemail.identities SET email=REPLACE(email,'@localhost','@gkn.co.id'); SELECT identity_id,user_id,email FROM roundcubemail.identities;"
systemctl reload apache2
