#!/usr/bin/env bash
# Cài máy chủ lần đầu, chạy trong cPanel > Terminal của đúng tài khoản chứa tên miền:
#   curl -fsSL https://raw.githubusercontent.com/vinbsgroup-netizen/quanlybe/main/server/install.sh | bash
# Tự hỏi cPanel thư mục gốc của tên miền, tải mã vào đó rồi gọi deploy.sh. Chạy lại không sao.
set -euo pipefail

DOMAIN="${DOMAIN:-quanlybe.vi-sos.com}"
REPO="${REPO:-https://github.com/vinbsgroup-netizen/quanlybe.git}"
BRANCH="${BRANCH:-main}"

fail() { printf '\nLỖI: %s\n' "$*" >&2; exit 1; }

# Bỏ phần chuyển hướng mà deploy.sh từng ghi vào [1]/.htaccess, giữ nguyên phần còn lại.
remove_rules() {
  local file="$1/.htaccess"
  grep -qsF '# BEGIN quanlybe' "$file" || return 0
  sed '/^# BEGIN quanlybe$/,/^# END quanlybe$/d' "$file" > "$file.new"
  if grep -q '[^[:space:]]' "$file.new"; then mv "$file.new" "$file"; else rm -f "$file.new" "$file"; fi
  echo "Đã gỡ luật chuyển hướng đặt nhầm ở $1"
}

main() {
  [ "$(id -u)" != 0 ] || fail "Đang dùng root. Mở Terminal trong cPanel của tài khoản chứa $DOMAIN."
  local root
  root=$(uapi DomainInfo single_domain_data domain="$DOMAIN" \
    | awk '$1 == "documentroot:" { print $2; exit }') || true
  [ -n "$root" ] && [ -d "$root" ] || fail "Tài khoản $(id -un) không có tên miền $DOMAIN."
  echo "Thư mục gốc của $DOMAIN: $root"

  # Luật nằm ở thư mục cha vẫn tác động xuống trang này và gây lỗi 500.
  local dir
  dir=$(dirname "$root")
  while [[ "$dir" == "$HOME"* ]]; do
    remove_rules "$dir"
    dir=$(dirname "$dir")
  done

  cd "$root"
  [ -d .git ] || git init -q
  git remote get-url origin >/dev/null 2>&1 || git remote add origin "$REPO"
  git fetch -q origin "$BRANCH"
  git symbolic-ref HEAD "refs/heads/$BRANCH"
  git pull --ff-only origin "$BRANCH"
  SKIP_PULL=1 DOMAIN="$DOMAIN" bash server/deploy.sh
}

main "$@"
