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

## Đưa lên mạng (cPanel)

Kho git nằm ngay trong thư mục gốc của tên miền. `deploy.sh` ghi `.htaccess` để mọi truy cập đi vào
`server/public`; mã nguồn, `.env` và cơ sở dữ liệu không mở được từ ngoài.

Lần đầu, mở cPanel > Terminal. Thư mục gốc xem ở cPanel > Domains:

```
cd ~/quanlybe.vi-sos.com
git init -b main
git remote add origin https://github.com/vinbsgroup-netizen/quanlybe.git
git pull origin main
bash server/deploy.sh
```

Những lần sau chỉ cần `bash server/deploy.sh`: lấy mã mới, cài thư viện, cập nhật cơ sở dữ liệu.

- Cần PHP 8.3 trở lên. Script tự tìm bản PHP của cPanel và tự chọn cho tên miền.
- Phải có chứng chỉ https thật, vì điện thoại từ chối chứng chỉ tự ký: cPanel > SSL/TLS Status > Run
  AutoSSL. Sau đó build ứng dụng với `SERVER_URL=https://quanlybe.vi-sos.com`.
- Dữ liệu nằm trong `server/database/database.sqlite`; mỗi lần chạy script giữ lại một bản `.bak`.
  Nên tự sao lưu thêm. Chưa thử với MySQL.
- Đổi `.env` thì chạy lại script để cấu hình có hiệu lực. Đừng đổi `APP_KEY` sau khi đã dùng: mã liên
  kết đang chờ sẽ hết hiệu lực.
- Nếu đứng sau proxy hoặc CDN, khai báo `trustProxies` trong `bootstrap/app.php`. Giới hạn số lần đăng
  nhập tính theo địa chỉ IP, nên thiếu bước này thì mọi người dùng bị tính chung.
