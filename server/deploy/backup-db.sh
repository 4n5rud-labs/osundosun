#!/bin/sh
# 매일 DB를 덤프해 GCS 백업 버킷에 올린다. crontab: 30 4 * * * /opt/osondoson/backup-db.sh
# VM이 망가져도 이 덤프와 사진 버킷으로 다시 세울 수 있다. 14일 지난 덤프는 버킷 수명 주기 규칙으로 지운다.
set -eu
STAMP=$(date +%Y%m%d)
FILE=/tmp/osondoson-$STAMP.dump
pg_dump --format=custom --dbname=osondoson --file="$FILE"
gcloud storage cp "$FILE" "gs://${BACKUP_BUCKET:?BACKUP_BUCKET 환경변수가 필요합니다}/db/"
rm -f "$FILE"
