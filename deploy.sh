#!/usr/bin/env bash
# Cập nhật máy chủ trên hosting cPanel: lấy mã mới, cài thư viện, cập nhật cơ sở dữ liệu.
#   cd ~/quanlybe.vi-sos.com && bash deploy.sh
# Chạy lại bao nhiêu lần cũng được. Cài lần đầu thì dùng install.sh.
set -euo pipefail

DOMAIN="${DOMAIN:-quanlybe.vi-sos.com}"
BRANCH="${BRANCH:-server}"
CHECK_URL="${CHECK_URL:-https://$DOMAIN/up}"

step() { printf '\n== %s\n' "$*"; }
fail() { printf '\nLỖI: %s\n' "$*" >&2; exit 1; }

# Laravel 13 cần PHP 8.3 trở lên. Trên cPanel, lệnh php mặc định thường là bản cũ hơn.
find_php() {
  local candidate
  for candidate in "${PHP_BIN:-}" /opt/cpanel/ea-php8{3,4,5}/root/usr/bin/php php; do
    [ -n "$candidate" ] && command -v "$candidate" >/dev/null 2>&1 || continue
    if "$candidate" -r 'exit(PHP_VERSION_ID >= 80300 ? 0 : 1);'; then
      command -v "$candidate"
      return
    fi
  done
  return 1
}

write_env() {
  [ -f .env ] && return
  sed -e 's|^APP_ENV=.*|APP_ENV=production|' \
      -e 's|^APP_DEBUG=.*|APP_DEBUG=false|' \
      -e "s|^APP_URL=.*|APP_URL=https://$DOMAIN|" \
      -e 's|^LOG_LEVEL=.*|LOG_LEVEL=warning|' .env.example > .env
  chmod 600 .env
}

main() {
  cd "$(dirname "${BASH_SOURCE[0]}")"
  [ -d .git ] || fail "Script này chỉ chạy trên hosting, trong thư mục do install.sh tạo ra."

  if [ -z "${SKIP_PULL:-}" ]; then
    step "Lấy mã mới từ git"
    # cPanel ghi bản PHP đang chọn vào public/.htaccess; giữ lại thay đổi đó khi lấy mã mới.
    git pull --ff-only --autostash origin "$BRANCH"
  fi

  step "Chuẩn bị PHP"
  PHP=$(find_php) || fail "Không thấy PHP 8.3 trở lên. Cài ea-php83 trong WHM > EasyApache 4."
  "$PHP" -v | head -n 1
  local extension
  for extension in pdo_sqlite mbstring openssl curl fileinfo; do
    "$PHP" -m | grep -qix "$extension" || fail "PHP thiếu phần mở rộng $extension."
  done
  # Trang web cũng phải chạy đúng bản PHP này, không chỉ dòng lệnh.
  if [[ "$PHP" =~ /opt/cpanel/(ea-php[0-9]+)/ ]] && command -v uapi >/dev/null 2>&1; then
    uapi LangPHP php_set_vhost_versions version="${BASH_REMATCH[1]}" vhost="$DOMAIN" \
      | grep -qE '^ *status: 1' && echo "Tên miền chạy ${BASH_REMATCH[1]}" \
      || echo "CHÚ Ý: tự chọn ${BASH_REMATCH[1]} cho $DOMAIN trong cPanel > MultiPHP Manager."
  fi

  step "Cài thư viện"
  # Cấu hình lưu tạm giữ đường dẫn và giá trị cũ, khiến các lệnh bên dưới làm việc nhầm chỗ.
  rm -f bootstrap/cache/*.php
  local composer
  composer=$(ls /opt/cpanel/composer/bin/composer 2>/dev/null || command -v composer.phar || command -v composer) \
    || fail "Không thấy composer."
  "$PHP" "$composer" install --no-dev --optimize-autoloader --no-interaction --no-progress

  step "Cấu hình và cơ sở dữ liệu"
  write_env
  grep -qE '^APP_KEY=.+' .env || "$PHP" artisan key:generate --force
  if grep -qE '^DB_CONNECTION=sqlite' .env; then
    if [ -s database/database.sqlite ]; then
      cp -p database/database.sqlite database/database.sqlite.bak
    else
      (umask 077; touch database/database.sqlite)
    fi
  fi
  "$PHP" artisan migrate --force
  # Hai trang web (chính sách quyền riêng tư, xoá tài khoản) tự biên dịch lần đầu mở, không cần lưu sẵn.
  "$PHP" artisan optimize --except=views

  step "Kiểm tra trang"
  local code
  code=$(curl -s -o /dev/null -w '%{http_code}' -m 20 "$CHECK_URL" || true)
  [ "$code" = 200 ] || fail "$CHECK_URL trả về $code. Xem cPanel > Errors và storage/logs/laravel.log."
  echo "XONG: $CHECK_URL đã chạy."
}

main "$@"
