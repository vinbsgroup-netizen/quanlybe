# Máy chủ Quản Lý Bé

Laravel 13, Sanctum. Giữ tài khoản quản trị, tài khoản con, cài đặt và báo cáo mới nhất của từng bé.
Mọi đường dẫn nằm trong `routes/api.php`.

## Chạy trên máy phát triển

```
composer install
copy .env.example .env
php artisan key:generate
php artisan migrate
php artisan serve --host 0.0.0.0 --port 8080
```

`--host 0.0.0.0` cho phép điện thoại cùng Wi-Fi gọi tới. Windows có thể hỏi quyền tường lửa cho PHP;
chọn cho phép với loại mạng mà Wi-Fi đang dùng (Private hoặc Public). Nếu điện thoại cắm cáp USB thì không cần mở tường lửa: chạy
`adb reverse tcp:8080 tcp:8080` và build ứng dụng với `SERVER_URL=http://127.0.0.1:8080`.

Chạy kiểm thử: `php artisan test`.

## Đưa lên mạng

- Cần PHP 8.3 trở lên và https. Thư mục gốc của trang web phải là `server/public`, không phải
  `server`.
- Trong `.env`: `APP_ENV=production`, `APP_DEBUG=false`, `APP_URL=https://...` và cơ sở dữ liệu thật.
  Mới thử với SQLite; chạy `php artisan migrate` và `php artisan test` lại nếu dùng MySQL.
- Đừng đổi `APP_KEY` sau khi đã dùng: mã liên kết đang chờ sẽ hết hiệu lực.
- Nếu đứng sau proxy hoặc CDN, khai báo `trustProxies` trong `bootstrap/app.php`. Giới hạn số lần đăng
  nhập tính theo địa chỉ IP, nên thiếu bước này thì mọi người dùng bị tính chung.
