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

Lần đầu, mở Terminal trong cPanel của đúng tài khoản chứa tên miền (không dùng root):

```
curl -fsSL https://raw.githubusercontent.com/vinbsgroup-netizen/quanlybe/main/server/install.sh | bash
```

`install.sh` hỏi cPanel thư mục gốc của tên miền rồi mới tải mã vào đó. Đặt nhầm ở thư mục cha thì luật
chuyển hướng làm cả trang báo lỗi 500; `deploy.sh` sẽ từ chối chạy trong trường hợp này.

Những lần sau, vào thư mục gốc đó và chạy `bash server/deploy.sh`: lấy mã mới, cài thư viện, cập nhật cơ sở dữ liệu.

- Cần PHP 8.3 trở lên. Script tự tìm bản PHP của cPanel và tự chọn cho tên miền.
- Phải có chứng chỉ https thật, vì điện thoại từ chối chứng chỉ tự ký: cPanel > SSL/TLS Status > Run
  AutoSSL. Sau đó build ứng dụng với `SERVER_URL=https://quanlybe.vi-sos.com`.
- Dữ liệu nằm trong `server/database/database.sqlite`; mỗi lần chạy script giữ lại một bản `.bak`.
  Nên tự sao lưu thêm. Chưa thử với MySQL.
- Đổi `.env` thì chạy lại script để cấu hình có hiệu lực. Đừng đổi `APP_KEY` sau khi đã dùng: mã liên
  kết đang chờ sẽ hết hiệu lực.
- Nếu đứng sau proxy hoặc CDN, khai báo `trustProxies` trong `bootstrap/app.php`. Giới hạn số lần đăng
  nhập tính theo địa chỉ IP, nên thiếu bước này thì mọi người dùng bị tính chung.
