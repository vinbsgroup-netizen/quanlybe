#!/usr/bin/env bash
# Cài máy chủ lần đầu, chạy trong cPanel > Terminal của đúng tài khoản chứa tên miền:
#   curl -fsSL https://raw.githubusercontent.com/vinbsgroup-netizen/quanlybe/main/server/install.sh | bash
# Đưa mã máy chủ (app, public, routes...) ra ngay thư mục của tên miền. Thư mục đang có được đổi tên và
# giữ lại, kèm chuyển .env và cơ sở dữ liệu sang bản mới.
set -euo pipefail

DOMAIN="${DOMAIN:-quanlybe.vi-sos.com}"
REPO="${REPO:-https://github.com/vinbsgroup-netizen/quanlybe.git}"
BRANCH="${BRANCH:-server}"

fail() { printf '\nLỖI: %s\n' "$*" >&2; exit 1; }

main() {
  [ "$(id -u)" != 0 ] || fail "Đang dùng root. Mở Terminal trong cPanel của tài khoản chứa $DOMAIN."
  local root site
  root=$(uapi DomainInfo single_domain_data domain="$DOMAIN" \
    | awk '$1 == "documentroot:" { print $2; exit }') || true
  [ -n "$root" ] || fail "Tài khoản $(id -un) không có tên miền $DOMAIN."
  site=$(dirname "$root")
  # Trang web chỉ được thấy public; phần còn lại, nhất là .env, phải nằm ngoài tầm với.
  [ "$(basename "$root")" = public ] && [[ "$site" == "$HOME"/?* ]] \
    || fail "Thư mục gốc của $DOMAIN đang là $root. Vào cPanel > Domains > Manage, đổi Document Root thành $DOMAIN/public rồi chạy lại."
  echo "Đặt mã máy chủ ở $site"

  if [ -d "$site/.git" ] && [ -f "$site/artisan" ]; then
    echo "Đã cài từ trước, chỉ cập nhật."
    DOMAIN="$DOMAIN" BRANCH="$BRANCH" bash "$site/deploy.sh"
    return
  fi

  # Tải xong hẳn mới đổi chỗ, để lỗi mạng giữa chừng không làm mất trang đang có.
  local stamp fresh old file
  stamp=$(date +%Y%m%d-%H%M%S)
  fresh="$HOME/quanlybe-moi-$stamp"
  old="$HOME/quanlybe-cu-$stamp"
  git clone -q --branch "$BRANCH" "$REPO" "$fresh"
  for file in .env database/database.sqlite; do
    if [ -s "$site/$file" ]; then cp -p "$site/$file" "$fresh/$file"
    elif [ -s "$site/server/$file" ]; then cp -p "$site/server/$file" "$fresh/$file"
    fi
  done
  [ ! -e "$site" ] || mv "$site" "$old"
  mv "$fresh" "$site"
  [ ! -e "$old" ] || echo "Thư mục cũ được giữ lại ở $old"

  SKIP_PULL=1 DOMAIN="$DOMAIN" bash "$site/deploy.sh"
}

main "$@"
