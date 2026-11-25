# Install

Fedora with Apache, MariaDB and PHP, Nextcloud from the archive. Run the commands as a normal user with `sudo`.

Paths used here:

| what | path |
|---|---|
| Nextcloud code | `/var/www/html/nextcloud` |
| data folder | `/srv/nextcloud-data` (outside the web root on purpose) |
| web server user | `apache` |
| server name | `cloud.example.lan` (change it) |

## 1. Packages

```
sudo dnf install httpd mod_ssl mariadb-server php php-fpm php-mysqlnd php-gd php-xml \
  php-mbstring php-intl php-process php-sodium php-gmp php-pecl-apcu php-pecl-zip \
  bzip2 tar policycoreutils-python-utils
sudo systemctl enable --now httpd mariadb php-fpm
```

The names can be different on your Fedora version. After installing, check that PHP has the modules Nextcloud needs:

```
php -m | grep -iE 'curl|dom|gd|mbstring|posix|zip|zlib|pdo_mysql|intl|apcu|sodium'
```

The required modules in the manual are: ctype, curl, DOM, fileinfo, GD, xml, mbstring, OpenSSL, posix, session, zip, zlib and one database connector (here `pdo_mysql`). Some are built into PHP and won't show up as separate packages. If one is missing, `dnf search` for it.

PHP settings go in `config/99-nextcloud.ini`. Copy it:

```
sudo cp config/99-nextcloud.ini /etc/php.d/
sudo systemctl restart php-fpm httpd
```

## 2. Database

```
sudo mariadb-secure-installation
sudo mariadb
```

In the MariaDB prompt:

```sql
CREATE DATABASE nextcloud CHARACTER SET utf8mb4 COLLATE utf8mb4_general_ci;
CREATE USER 'nextcloud'@'localhost' IDENTIFIED BY 'change-this-password';
GRANT ALL PRIVILEGES ON nextcloud.* TO 'nextcloud'@'localhost';
FLUSH PRIVILEGES;
EXIT;
```

## 3. Download and unpack

```
cd /tmp
curl -LO https://download.nextcloud.com/server/releases/latest.tar.bz2
curl -LO https://download.nextcloud.com/server/releases/latest.tar.bz2.sha256
sha256sum -c latest.tar.bz2.sha256
sudo tar -xjf latest.tar.bz2 -C /var/www/html
```

Look at the result of `sha256sum -c`. It must say `OK`. If it does not, delete the file and download again.

Make the data folder and give both to the web server user:

```
sudo mkdir -p /srv/nextcloud-data
sudo chown -R apache:apache /var/www/html/nextcloud /srv/nextcloud-data
sudo chmod 750 /srv/nextcloud-data
```

## 4. SELinux

This is the step people forget. SELinux blocks Apache from writing to these folders, and Nextcloud then shows blank pages or "permission denied" in its log. These are the labels from the Nextcloud manual (paths adjusted), plus one for the data folder:

```
sudo semanage fcontext -a -t httpd_sys_rw_content_t '/var/www/html/nextcloud/data(/.*)?'
sudo semanage fcontext -a -t httpd_sys_rw_content_t '/var/www/html/nextcloud/config(/.*)?'
sudo semanage fcontext -a -t httpd_sys_rw_content_t '/var/www/html/nextcloud/apps(/.*)?'
sudo semanage fcontext -a -t httpd_sys_rw_content_t '/var/www/html/nextcloud/.htaccess'
sudo semanage fcontext -a -t httpd_sys_rw_content_t '/var/www/html/nextcloud/.user.ini'
sudo semanage fcontext -a -t httpd_sys_rw_content_t '/var/www/html/nextcloud/3rdparty/aws/aws-sdk-php/src/data/logs(/.*)?'
sudo semanage fcontext -a -t httpd_sys_rw_content_t '/srv/nextcloud-data(/.*)?'
sudo restorecon -Rv /var/www/html/nextcloud /srv/nextcloud-data
```

Then the booleans:

```
sudo setsebool -P httpd_unified off
sudo setsebool -P httpd_can_network_connect on
```

`httpd_can_network_connect` lets Nextcloud reach the internet (app store, update check, sharing with other servers). If the server must never connect out, leave it off, but then those features won't work.

Do not use the "one rule for everything" shortcut from the troubleshooting section of the manual. The manual itself says it works like turning SELinux off.

## 5. Apache and HTTPS

Make the certificate first (see `access.md`, the HTTPS part). Then:

```
sudo cp config/nextcloud.conf /etc/httpd/conf.d/nextcloud.conf
sudo apachectl configtest
sudo systemctl restart httpd
```

Apache's own WebDAV module must be off for Nextcloud, because Nextcloud has its own. The `Dav off` line in the config does that.

## 6. Install with occ

`occ` is Nextcloud's command line tool. Run it as the web server user so file owners stay right:

```
sudo -u apache php /var/www/html/nextcloud/occ maintenance:install \
  --database mysql --database-name nextcloud --database-user nextcloud \
  --admin-user admin --data-dir /srv/nextcloud-data
```

It asks for the database password and the admin password. Typing them in the prompt keeps them out of your shell history.

## 7. After the install

```
# which names the server answers to. Without this you get "untrusted domain"
sudo -u apache php /var/www/html/nextcloud/occ config:system:set trusted_domains 1 --value=cloud.example.lan
sudo -u apache php /var/www/html/nextcloud/occ config:system:set overwrite.cli.url --value=https://cloud.example.lan/

# memory cache
sudo -u apache php /var/www/html/nextcloud/occ config:system:set memcache.local --value='\OC\Memcache\APCu'

sudo -u apache php /var/www/html/nextcloud/occ status
```

Open `https://cloud.example.lan/`, log in as admin, and look at Administration settings, Overview. It lists what is still wrong (cron, missing indexes, PHP limits). `troubleshooting.md` covers the usual ones.

Next: `access.md` to make it reachable only through the VPN, and `maintenance.md` for the cron timer and backups.
