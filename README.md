# Máy chủ VinBS Kids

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

Hosting dùng nhánh `server`: chỉ có nội dung thư mục này, đặt ngay ở gốc. GitHub Actions tự cập nhật
nhánh đó mỗi khi đẩy lên `main`, nên đừng sửa thẳng trên nhánh `server`.

Document Root của tên miền (cPanel > Domains) phải là `quanlybe.vi-sos.com/public`. Lần đầu, mở Terminal
trong cPanel của đúng tài khoản chứa tên miền, không dùng root:

```
curl -fsSL https://raw.githubusercontent.com/vinbsgroup-netizen/quanlybe/main/server/install.sh | bash
```

Thư mục đang có được đổi tên thành `~/quanlybe-cu-...`, không bị xoá. Những lần sau:

```
cd ~/quanlybe.vi-sos.com && bash deploy.sh
```

- Cần PHP 8.3 trở lên. Script tự tìm bản PHP của cPanel và tự chọn cho tên miền.
- Phải có chứng chỉ https thật, vì điện thoại từ chối chứng chỉ tự ký: cPanel > SSL/TLS Status > Run
  AutoSSL. Sau đó build ứng dụng với `SERVER_URL=https://quanlybe.vi-sos.com`.
- Dữ liệu nằm trong `database/database.sqlite`; mỗi lần chạy script giữ lại một bản `.bak`.
  Nên tự sao lưu thêm. Chưa thử với MySQL.
- Đổi `.env` thì chạy lại script để cấu hình có hiệu lực. Đừng đổi `APP_KEY` sau khi đã dùng: mã liên
  kết đang chờ sẽ hết hiệu lực.
- Nếu đứng sau proxy hoặc CDN, khai báo `trustProxies` trong `bootstrap/app.php`. Giới hạn số lần đăng
  nhập tính theo địa chỉ IP, nên thiếu bước này thì mọi người dùng bị tính chung.

## Đăng nhập bằng Google

Trên Android, màn đăng nhập có nút "Tiếp tục với Google" khi máy chủ có khoá Google. Ứng dụng mở `/auth/google`
trong tab Chrome, Google trả về `/auth/google/callback`, máy chủ chuyển tab về ứng dụng kèm mã dùng một lần và
ứng dụng đổi mã lấy phiên đăng nhập ở `/api/google-login`. Email Google trùng tài khoản đã có thì vào tài khoản đó;
chưa có thì tạo tài khoản mới không mật khẩu (đặt sau bằng "Quên mật khẩu?"). Chỉ xin email, không lấy tên hay ảnh.

Dùng chung OAuth client loại Web của dự án ntracnghiem:

1. Google Cloud Console > APIs & Services > Credentials, mở OAuth client mà ntracnghiem đang dùng, thêm vào
   **Authorized redirect URIs**: `https://quanlybe.vi-sos.com/auth/google/callback`. Lưu.
2. Nếu Google báo tên miền chưa được phép: Google Auth Platform > Branding > Authorized domains, thêm `vi-sos.com`.
3. Trong `~/quanlybe.vi-sos.com/.env` trên hosting, thêm hai dòng, chép giá trị từ `.env` của ntracnghiem:

```
GOOGLE_CLIENT_ID=<giá trị GOOGLE_CLIENT_ID của ntracnghiem>
GOOGLE_CLIENT_SECRET=<giá trị GOOGLE_CLIENT_SECRET của ntracnghiem>
```

4. Chạy `bash deploy.sh`. Mở `https://quanlybe.vi-sos.com/api/auth-options`: phải thấy `{"google":true}`.

Trang chọn tài khoản của Google ghi tên ứng dụng của màn hình xin quyền (OAuth consent screen) chung, hiện là
"luyenthi". Muốn Google ghi "VinBS Kids" thì tạo dự án Google Cloud riêng với OAuth client riêng rồi thay hai
dòng trên; ứng dụng không cần build lại.

## Gửi thư quên mật khẩu

Bố mẹ bấm "Quên mật khẩu?" trong ứng dụng hoặc mở `/quen-mat-khau`, máy chủ gửi thư có đường dẫn tới
`/dat-lai-mat-khau/...` để đặt mật khẩu mới. Thư đi qua Resend, dùng chung tài khoản và tên miền đã xác minh
với dự án ntracnghiem.

Trên hosting, mở `~/quanlybe.vi-sos.com/.env` bằng cPanel > File Manager và **sửa** dòng `APP_NAME` (tên người
gửi và tên ở đầu thư) cùng các dòng `MAIL_` có sẵn như dưới đây. Đừng thêm dòng mới trùng tên: Laravel dùng dòng
đứng trước và bỏ qua dòng sau.

```
APP_NAME="VinBS Kids"
MAIL_MAILER=smtp
MAIL_SCHEME=null
MAIL_HOST=smtp.resend.com
MAIL_PORT=587
MAIL_USERNAME=resend
MAIL_PASSWORD=<khoá API Resend: chép giá trị MAIL_PASSWORD trong .env của ntracnghiem>
MAIL_FROM_ADDRESS=noreply@luyenthitracnghiemphaply.com
MAIL_FROM_NAME="${APP_NAME}"
```

Sửa xong chạy `bash deploy.sh` để cấu hình có hiệu lực, rồi thử "Quên mật khẩu?" với email của mình. Chưa sửa
thì `MAIL_MAILER=log`: ứng dụng vẫn báo đã gửi nhưng thư chỉ ghi vào `storage/logs/laravel.log`. Gửi lỗi thì
ứng dụng báo "Chưa gửi được thư" và lỗi ghi trong cùng tệp log.

- Gói miễn phí của Resend gửi tối đa 100 thư mỗi ngày, chia chung với ntracnghiem.
- Muốn gửi từ tên miền riêng: thêm tên miền trong Resend, thêm các bản ghi DNS Resend đưa ra trong cPanel >
  Zone Editor, xác minh, rồi đổi `MAIL_FROM_ADDRESS`.

## Phát hành bản ứng dụng mới

1. Tăng `version` trong `pubspec.yaml`, ví dụ `1.2.0+3`. Số sau dấu `+` phải lớn hơn bản trước, vì ứng dụng
   chỉ so số này.
2. Build: `flutter build apk --release --flavor direct --dart-define=SERVER_URL=https://quanlybe.vi-sos.com`.
3. Đổi tên `build/app/outputs/flutter-apk/app-direct-release.apk` thành `quanlybe-1.2.0-3.apk`, đúng với `version`.
   Sai số này thì điện thoại báo có bản mới mãi, hoặc không báo.
4. Tải tệp lên `~/quanlybe.vi-sos.com/public/download` bằng cPanel > File Manager. Không cần chạy `deploy.sh`.

Điện thoại báo trong lần mở ứng dụng tới. Muốn rút lại một bản thì xoá tệp đó. Mọi bản phải ký cùng một
khoá, nếu không Android từ chối cài đè. Thư mục này ai có địa chỉ cũng tải được.
