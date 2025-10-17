#!/bin/sh
#
# Backup database and upload to remote archive

set -eu

SCRIPT_DIR="$(CDPATH= cd -- "$(dirname "$0")" && pwd -P)"
cd "$SCRIPT_DIR"

set -a
. ./.env
set +a

if [ -z "${BACKUP_GPG_RECIPIENT:-}" ]; then
  echo "Set BACKUP_GPG_RECIPIENT to the GPG key identifier to encrypt the backup." >&2
  exit 1
fi

SQL_FILE="/tmp/vaultwarden.sql"
ARCHIVE_FILE="$SQL_FILE.gpg"
trap 'rm -f -- "$SQL_FILE" "$ARCHIVE_FILE"' EXIT

docker compose exec mariadb sh -c 'mariadb-dump --single-transaction -u"$MARIADB_USER" -p"$MARIADB_PASSWORD" "$MARIADB_DATABASE"' > "$SQL_FILE"

gpg --batch --yes -er "$BACKUP_GPG_RECIPIENT" -o "$ARCHIVE_FILE" "$SQL_FILE"

BACKUP_DIR="$SCRIPT_DIR/backup"
mkdir -p "$BACKUP_DIR"
cp "$ARCHIVE_FILE" "$BACKUP_DIR"/
rclone sync "$ARCHIVE_FILE" "backup:"

rm -f -- "$SQL_FILE"
