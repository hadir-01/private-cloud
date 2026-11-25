#!/bin/bash
# simple nextcloud backup: config, data and database
# run as root:  sudo bash backup.sh /path/to/backup/folder
# the backup folder should be on another disk, and encrypted

set -euo pipefail

NC=/var/www/html/nextcloud
DATA=/srv/nextcloud-data
DEST=${1:?usage: backup.sh /path/to/backup/folder}

STAMP=$(date +%F_%H%M)
OUT="$DEST/nextcloud-$STAMP"

occ() {
    runuser -u apache -- php "$NC/occ" "$@"
}

mkdir -p "$OUT"
chmod 700 "$OUT"

# always leave maintenance mode, even if a step below fails
trap 'occ maintenance:mode --off' EXIT
occ maintenance:mode --on

rsync -a "$NC/config" "$OUT/"
rsync -a --delete "$DATA/" "$OUT/data/"
mysqldump --single-transaction nextcloud > "$OUT/nextcloud.sql"

echo "backup done: $OUT"
