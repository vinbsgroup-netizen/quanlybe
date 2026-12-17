#!/usr/bin/env bash
# Cài hoặc cập nhật máy chủ trên hosting cPanel. Chạy lại bao nhiêu lần cũng được:
#   bash server/deploy.sh
# Kho git nằm ngay ở thư mục gốc của tên miền; mọi truy cập được chuyển vào server/public.
set -euo pipefail

DOMAIN="${DOMAIN:-quanlybe.vi-sos.com}"
BRANCH="${BRANCH:-main}"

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

# Chuyển mọi truy cập vào server/public. Không để tệp này trong git vì cPanel cũng ghi vào đó.
write_htaccess() {
  local marker='# BEGIN quanlybe'
  [ -f .htaccess ] && grep -qF "$marker" .htaccess && return
  local old=''
  [ -f .htaccess ] && old=$(cat .htaccess)
  {
    cat <<'HTACCESS'
# BEGIN quanlybe
Options -Indexes
RewriteEngine On
# Chừa lại đường dẫn cPanel dùng để cấp chứng chỉ https.
RewriteCond %{REQUEST_URI} !^/\.well-known/
RewriteRule ^(.*)$ server/public/$1 [L]
# END quanlybe
HTACCESS
    [ -z "$old" ] || printf '\n%s\n' "$old"
  } > .htaccess.new
  mv .htaccess.new .htaccess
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
  cd "$(dirname "${BASH_SOURCE[0]}")/.."

  if [ -z "${SKIP_PULL:-}" ]; then
    step "Lấy mã mới từ git"
    git pull --ff-only origin "$BRANCH"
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
  write_htaccess

  cd server
  step "Cài thư viện"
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
  # Máy chủ này không có trang giao diện nào nên bỏ qua bước views.
  "$PHP" artisan optimize --except=views

  step "Xong. Kiểm tra: https://$DOMAIN/up"
}

main "$@"
