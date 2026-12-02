#!/usr/bin/env bash
# Nạp dữ liệu bàn giao: database (database/dump/caycanh.sql) + ảnh (database/dump/media).
# Chạy trong thư mục web/, sau khi đã có .env trỏ tới một database RỖNG.
#   ./deploy/restore-data.sh
# CẢNH BÁO: ghi đè toàn bộ bảng trong database đang cấu hình ở .env.
set -euo pipefail

APP_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$APP_DIR"

DUMP="database/dump/caycanh.sql"
MEDIA="database/dump/media"

env_value() {
  # Lấy giá trị từ .env (bỏ dấu nháy); biến môi trường cùng tên được ưu tiên
  local key="$1" current="${!1:-}"
  if [[ -n "$current" ]]; then echo "$current"; return; fi
  grep -E "^${key}=" .env 2>/dev/null | tail -n1 | cut -d= -f2- | sed -E 's/^"(.*)"$/\1/; s/^'"'"'(.*)'"'"'$/\1/'
}

DB_HOST="$(env_value DB_HOST)"; DB_HOST="${DB_HOST:-127.0.0.1}"
DB_PORT="$(env_value DB_PORT)"; DB_PORT="${DB_PORT:-3306}"
DB_DATABASE="$(env_value DB_DATABASE)"
DB_USERNAME="$(env_value DB_USERNAME)"
DB_PASSWORD="$(env_value DB_PASSWORD)"

[[ -f "$DUMP" ]] || { echo "Không thấy $DUMP"; exit 1; }
[[ -n "$DB_DATABASE" && -n "$DB_USERNAME" ]] || { echo "Thiếu DB_DATABASE / DB_USERNAME trong .env"; exit 1; }

read -r -p "Nạp dữ liệu vào database '$DB_DATABASE' tại $DB_HOST:$DB_PORT (ghi đè bảng hiện có)? [y/N] " answer
[[ "$answer" =~ ^[Yy]$ ]] || { echo "Đã huỷ."; exit 0; }

echo "→ Nạp database"
MYSQL_PWD="$DB_PASSWORD" mysql --protocol=TCP -h "$DB_HOST" -P "$DB_PORT" -u "$DB_USERNAME" \
  --default-character-set=utf8mb4 "$DB_DATABASE" < "$DUMP"

echo "→ Chép ảnh vào storage/app/public"
mkdir -p storage/app/public
cp -R "$MEDIA"/. storage/app/public/

echo "→ Tạo symlink public/storage và xoá cache"
php artisan storage:link 2>/dev/null || true
php artisan optimize:clear >/dev/null

echo "✓ Xong. Kiểm tra: php artisan migrate:status (mọi migration phải là Ran)"
