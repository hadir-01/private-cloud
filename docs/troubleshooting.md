# Troubleshooting

Where the logs are:

| log | path |
|---|---|
| Nextcloud | `/srv/nextcloud-data/nextcloud.log` |
| Apache | `/var/log/httpd/error_log` |
| PHP-FPM | `/var/log/php-fpm/www-error.log` |
| SELinux denials | `sudo ausearch -m avc -ts recent` |
| cron timer | `journalctl -u nextcloudcron` |

## "Access through untrusted domain"

The name or address you typed is not in `trusted_domains`.

```
sudo -u apache php /var/www/html/nextcloud/occ config:system:get trusted_domains
sudo -u apache php /var/www/html/nextcloud/occ config:system:set trusted_domains 2 --value=10.8.0.1
```

## Blank page, error 500, or "permission denied" in the log

On Fedora this is SELinux most of the time. Check:

```
ls -Zd /var/www/html/nextcloud/config /var/www/html/nextcloud/data /srv/nextcloud-data
sudo ausearch -m avc -ts recent
```

The folders should have `httpd_sys_rw_content_t`. If not, run the `semanage fcontext` and `restorecon` lines from `install.md` again. The manual says SELinux does not log everything, so a problem can be real even with no denial in the log. The package `setroubleshoot` and the command `sealert -a /var/log/audit/audit.log` help to read the denials.

Do not turn SELinux off to "see if it works". If it works, you still don't know the right label.

Also check the owner: `ls -l /var/www/html/nextcloud` should show `apache apache`.

## The page works at home but not through the VPN

```
sudo wg show                        # is the device listed, and "latest handshake" recent?
sudo firewall-cmd --get-active-zones  # is wg0 in the vpn zone?
sudo firewall-cmd --zone=vpn --list-all
```

- no handshake: wrong keys, wrong port, or the router does not forward UDP 51820
- handshake ok but no page: firewall zone, or Apache listens on a different address, or the device cannot resolve the name (try the IP)

## Warnings in Administration, Overview

| warning | what to try |
|---|---|
| missing indexes | `sudo -u apache php /var/www/html/nextcloud/occ db:add-missing-indices` |
| missing optional columns or repair needed | `sudo -u apache php /var/www/html/nextcloud/occ maintenance:repair --include-expensive` |
| background jobs did not run | check the timer (`maintenance.md`) |
| PHP memory limit too low | `memory_limit` in `config/99-nextcloud.ini`, restart php-fpm |
| no memory cache | the `memcache.local` step in `install.md`, and `apc.enable_cli = 1` |
| not using HTTPS, or wrong cookies | open it with `https://`, and check `overwrite.cli.url` |

## Upload of a big file fails

- `upload_max_filesize`, `post_max_size` and `max_execution_time` in the PHP ini file. Restart php-fpm and httpd after a change
- the `.user.ini` file in the Nextcloud folder, php-fpm reads it and it can override the ini file. An update can put it back
- not enough free space in `/tmp` or on the data disk

## The browser or app complains about the certificate

- the certificate must contain the name AND the address in `subjectAltName` (see `access.md`). A certificate with only a `CN` is refused by modern browsers
- the device must trust that certificate
- the certificate may be expired: `openssl x509 -in /etc/pki/tls/certs/nextcloud.crt -noout -dates`

## I forgot the admin password

```
sudo -u apache php /var/www/html/nextcloud/occ user:resetpassword admin
```

## Nextcloud is stuck in maintenance mode

A backup or update stopped in the middle.

```
sudo -u apache php /var/www/html/nextcloud/occ maintenance:mode --off
```

## Cron is not running

```
systemctl list-timers | grep nextcloud
systemctl status nextcloudcron.service
journalctl -u nextcloudcron -n 50
```

If the service says the condition failed, `occ status` is reporting a problem. Run it by hand and read the message.

## Nothing works after the PC was off

Check that the VPN interface and the services started: `systemctl status wg-quick@wg0 httpd mariadb php-fpm`. If Apache listens only on the VPN address and the VPN started later, restart Apache.
