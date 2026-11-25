# private-cloud

Notes for running a private cloud with Nextcloud on Fedora, instead of keeping files on someone else's cloud storage. The files stay on my own machine and I decide who can reach them.

## The setup

| part | what |
|---|---|
| system | Fedora Linux |
| web server | Apache (httpd) |
| database | MariaDB |
| app | Nextcloud |
| hardware | a normal PC or laptop, not a dedicated server |
| access | through a VPN |

## Why

The idea is to replace third-party cloud storage with a private one that I control. The files sit on a disk in my own machine, not on a company's servers, and Nextcloud still gives sync, calendar and contacts for phone and laptop.

## What is in here

```
docs/
  install.md           from a clean Fedora to a working Nextcloud
  access.md            VPN, firewall and HTTPS, so only my devices can connect
  maintenance.md       background jobs, backup, restore, updates
  troubleshooting.md   the problems I would check first
  migration.md         moving files, contacts and calendar over
config/                example config files (Apache, PHP, systemd timer)
scripts/
  backup.sh            simple backup: config, data and database
```

## Read this first

- This is a guide. The commands follow the official Nextcloud admin manual (read on 25 Nov 2026) and were not re-tested on a clean machine for this repo. Try them on a spare VM first.
- It uses the manual install from the Nextcloud archive, because that fits an Apache and MariaDB setup.
- Package names change between Fedora releases. If `dnf` can't find one, use `dnf search`.
- Passwords in the examples are fake. Change all of them.
- Nextcloud's own docs always win if they say something different: https://docs.nextcloud.com/server/latest/admin_manual/

## Short version

1. Install the packages, start httpd, mariadb and php-fpm.
2. Make the database. Unpack Nextcloud to `/var/www/html/nextcloud`, data in `/srv/nextcloud-data`.
3. Set the SELinux labels. Without this it will not work on Fedora.
4. Apache virtual host with HTTPS, then `occ maintenance:install`.
5. Put the server behind a VPN and close everything else in the firewall.
6. Cron timer, backups, updates.
