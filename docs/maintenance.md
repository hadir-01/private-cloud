# Maintenance

## Background jobs

Nextcloud needs to run small jobs every few minutes (clean up, notifications, checking files). The default way only runs a job when someone opens the page, which is not reliable. Use a systemd timer, as the manual describes.

```
sudo cp config/nextcloudcron.service config/nextcloudcron.timer /etc/systemd/system/
sudo systemctl daemon-reload
sudo systemctl enable --now nextcloudcron.timer
systemctl list-timers | grep nextcloud
```

The service runs as `apache`, and `ExecCondition` skips the run if Nextcloud is not in a normal state (for example during an update). After the first run Nextcloud switches itself to "Cron" in Administration settings, Basic settings.

Optional: tell Nextcloud to do heavy jobs at night. The manual says the value is an hour in UTC and the jobs run in the 4 hours after it:

```
sudo -u apache php /var/www/html/nextcloud/occ config:system:set maintenance_window_start --type=integer --value=1
```

## Backup

Three things to save:

1. the `config` folder (has the keys and the database password)
2. the data folder `/srv/nextcloud-data`
3. the database

`scripts/backup.sh` does all three. It puts Nextcloud in maintenance mode first so files and database match, and takes it out of maintenance mode at the end, even if something fails.

```
sudo bash scripts/backup.sh /mnt/backup-disk/nextcloud
```

Notes:

- the backup folder must be on another disk, not the same one. A backup on the same disk is not a backup
- the database dump has password hashes and the data folder has all your files. Keep the backup disk encrypted
- while it runs (maybe a few minutes) Nextcloud shows a maintenance page, so run it at night
- a backup you never restored is a guess. Try a restore on a spare machine once

## Restore

On a clean Fedora with the same packages and the same paths (`install.md`, steps 1 to 5, no `occ maintenance:install`):

```
# files
sudo rsync -a /mnt/backup-disk/nextcloud/nextcloud-DATE/data/ /srv/nextcloud-data/
sudo rsync -a /mnt/backup-disk/nextcloud/nextcloud-DATE/config /var/www/html/nextcloud/
sudo chown -R apache:apache /var/www/html/nextcloud /srv/nextcloud-data
sudo restorecon -Rv /var/www/html/nextcloud /srv/nextcloud-data

# database (the empty database and the user from install.md step 2 must exist)
sudo mariadb nextcloud < /mnt/backup-disk/nextcloud/nextcloud-DATE/nextcloud.sql

# let nextcloud check itself
sudo -u apache php /var/www/html/nextcloud/occ maintenance:data-fingerprint
sudo -u apache php /var/www/html/nextcloud/occ maintenance:mode --off
```

Use the same Nextcloud version for the restore as the backup came from, then update.

## Updates

Three kinds:

| what | how |
|---|---|
| Fedora, Apache, PHP, MariaDB | `sudo dnf upgrade`, then restart httpd, php-fpm and mariadb if they were updated |
| Nextcloud itself | the command line updater, run as the web server user |
| Nextcloud apps | Apps page in the web interface, or `occ app:update --all` |

Before a Nextcloud update, make a backup.

```
sudo -u apache php /var/www/html/nextcloud/updater/updater.phar
```

The updater needs the `phar` PHP module. Do not skip major versions, update one major version at a time. Nextcloud's release notes say which are safe.

The manual also describes updating through the web interface, which needs `httpd_unified` turned on for a while. The command line updater avoids that, so the setting can stay off.

## A normal PC is not a server

The PC that runs the cloud also gets closed, sleeps and reboots. If it sleeps, the cloud is gone for the phone. To stop the laptop from sleeping when the lid is closed and the power is plugged in:

```
sudo mkdir -p /etc/systemd/logind.conf.d
printf '[Login]\nHandleLidSwitchExternalPower=ignore\n' | sudo tee /etc/systemd/logind.conf.d/lid.conf
sudo systemctl restart systemd-logind
```

Restarting `systemd-logind` can end your desktop session on some setups, so save your work first. Also check the power settings of the desktop so the machine doesn't suspend after some idle time.

Things to check once a month:

- `df -h` (is the data disk getting full?)
- `systemctl list-timers | grep nextcloud` (does the cron timer run?)
- the Overview page in Nextcloud administration (no red warnings?)
- the last backup, and the date of the certificate
