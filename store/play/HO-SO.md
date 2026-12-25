# Hồ sơ đăng VinBS Kids lên Google Play

Đi theo thứ tự các mục trong Play Console. Phần trong khung xám là để chép nguyên văn vào ô tương ứng.

## 0. Chuẩn bị

| Thứ cần | Ở đâu |
|---|---|
| Tệp ứng dụng (AAB) | [1-Tai-len-CH-Play/quanlybe-1.3.1-5.aab](1-Tai-len-CH-Play/), bản 1.3.1, mã bản 5 |
| Icon 512×512 | [2-Do-hoa/icon-512x512.png](2-Do-hoa/icon-512x512.png) |
| Ảnh bìa 1024×500 | [2-Do-hoa/anh-bia-1024x500.png](2-Do-hoa/anh-bia-1024x500.png) |
| 8 ảnh màn hình 1080×1920 | [2-Do-hoa/anh-man-hinh/](2-Do-hoa/anh-man-hinh/), tải lên theo số đầu tên tệp, 01 tới 08 |
| Chính sách quyền riêng tư | https://quanlybe.vi-sos.com/chinh-sach-quyen-rieng-tu |
| Trang xoá tài khoản | https://quanlybe.vi-sos.com/xoa-tai-khoan |
| Tài khoản thử cho người duyệt | `C:\Users\Administrator\quanlybe-keys\tai-khoan-thu-google-play.txt` (không đưa lên git) |
| Khoá tải lên | `C:\Users\Administrator\quanlybe-keys\` (sao lưu trước khi làm gì khác) |

Mọi thứ nằm trong thư mục `store/play` này:

- `1-Tai-len-CH-Play`: tệp AAB, tệp duy nhất CH Play nhận;
- `2-Do-hoa`: icon, ảnh bìa, 8 ảnh màn hình;
- `3-Viec-tren-may-chu`: `DOC-TRUOC.txt` (việc trên hosting) và tệp APK tự cập nhật, không dùng cho CH Play;
- `4-Video`: video cho các khai báo, tải lên YouTube rồi dán đường dẫn (tệp lớn, không đưa lên git);
- `huong-dan-ch-play.html`: hồ sơ này dạng trang web, có nút Chép và số ký tự. Sửa hồ sơ xong thì chạy
  `python store/play/build_guide.py` để dựng lại.

Tệp AAB và APK không đưa lên git (tệp lớn); build xong thì chép vào hai thư mục trên, đặt tên
`quanlybe-<phiên bản>-<mã bản>.aab` / `.apk`.

Đã lỡ tải AAB 1.3.0 (4) lên bản nháp thì xoá nó khỏi bản phát hành và tải AAB 1.3.1 (5) thay vào: bản 5 có
đăng nhập bằng Google và hộp thoại vị trí ghi rõ "kể cả khi ứng dụng đã đóng", đúng điều Google đòi. Quay video
khai báo vị trí bằng bản 5.

**Làm xong trước khi gửi duyệt.** Ngày 24/12/2026 máy chủ thật vẫn chạy bản cũ: trang chính sách còn ghi tên cũ
"Quản Lý Bé" và chưa có trang quên mật khẩu. Người duyệt đối chiếu tên trong chính sách quyền riêng tư với tên
ứng dụng, nên cập nhật máy chủ trước:

1. Làm theo [3-Viec-tren-may-chu/DOC-TRUOC.txt](3-Viec-tren-may-chu/DOC-TRUOC.txt): sửa `APP_NAME`, các dòng `MAIL_`
   và thêm `GOOGLE_CLIENT_ID`, `GOOGLE_CLIENT_SECRET` trong `.env`; thêm địa chỉ chuyển về trong Google Cloud
   Console; chạy `deploy.sh`; tải tệp APK lên `public/download`.
2. Mở trên điện thoại và kiểm tra:
   - https://quanlybe.vi-sos.com/chinh-sach-quyen-rieng-tu có tiêu đề "Chính sách quyền riêng tư của VinBS Kids";
   - https://quanlybe.vi-sos.com/xoa-tai-khoan mở được;
   - https://quanlybe.vi-sos.com/quen-mat-khau gửi được thư tới email của bạn.
3. Đăng nhập ứng dụng bằng tài khoản thử cho người duyệt, thấy bé "Bé Na".
4. Đăng xuất, bấm "Tiếp tục với Google", chọn một tài khoản Gmail: vào được màn chính. Trang Google sẽ ghi tên
   "luyenthi" vì dùng chung màn hình xin quyền với ntracnghiem (xem mục "Đăng nhập bằng Google" trong
   `server/README.md`).

Tên miền `quanlybe.vi-sos.com` và mã gói `com.vinbs.quanlybe` giữ tên cũ; người dùng không thấy, không cần đổi.

Build lại AAB khi đổi mã: tăng số sau dấu `+` của `version` trong `pubspec.yaml`, rồi chạy

```
flutter build appbundle --release --flavor play --dart-define=SERVER_URL=https://quanlybe.vi-sos.com
```

Vẽ lại ảnh khi đổi giao diện: `flutter test store/screenshots/render_test.dart`, rồi
`python store/screenshots/compose.py`. Ảnh bìa: `python store/screenshots/feature_graphic.py`.

## 1. Tạo tài khoản nhà phát triển

- https://play.google.com/console, phí 25 USD một lần, xác minh giấy tờ tùy thân và số điện thoại.
- Tên nhà phát triển: **VinBS**. Email liên hệ: **vinbsgroup@gmail.com**.
- Tài khoản cá nhân tạo sau tháng 11/2023 phải chạy thử nghiệm kín với ít nhất 12 người, liên tục 14
  ngày, mới được xin phát hành chính thức (mục 5). Tài khoản tổ chức cần số D-U-N-S và không phải qua bước này.

## 2. Tạo ứng dụng

| Ô | Điền |
|---|---|
| Tên ứng dụng | `VinBS Kids: Giờ chơi & Bài tập` |
| Ngôn ngữ mặc định | Tiếng Việt – vi-VN |
| Ứng dụng hay trò chơi | Ứng dụng |
| Miễn phí hay có phí | Miễn phí |

Tích hai ô cam kết về chính sách và luật xuất khẩu Hoa Kỳ.

## 3. Trang thông tin chính (Main store listing)

**Tên ứng dụng** (tối đa 30 ký tự):

```
VinBS Kids: Giờ chơi & Bài tập
```

**Mô tả ngắn** (tối đa 80 ký tự):

```
Hết giờ chơi game, xem video thì bé làm bài nhỏ để chơi tiếp. Bố mẹ xem từ xa.
```

**Mô tả đầy đủ** (tối đa 4000 ký tự):

```
VinBS Kids giúp bố mẹ giới hạn thời gian bé chơi game và xem video mà không phải giằng co. Hết giờ, màn hình tự khoá. Bé làm đúng vài bài tập nhỏ là được chơi tiếp. Vừa chơi, vừa học đọc, học tính mỗi ngày.

CÁCH DÙNG
• Cài VinBS Kids trên máy của bố mẹ và trên máy của bé.
• Trên máy của bố mẹ: tạo tài khoản, thêm bé, lấy mã liên kết.
• Trên máy của bé: nhập mã, đặt mã PIN cho bố mẹ, cấp quyền.
• Bố mẹ bật "Giám sát giờ chơi" là xong.

KHI HẾT GIỜ
• Bé chơi game hoặc xem video đủ 15 phút thì màn hình khoá lại. Bố mẹ chỉnh được từ 15 đến 60 phút.
• Bé làm đúng 3 bài thì được chơi tiếp một lượt. Bố mẹ chỉnh được từ 3 đến 10 bài.
• Ba dạng bài: đọc số, đọc chữ, phép tính. Bốn trình độ: Mầm non, Lớp 1, Lớp 2, Lớp 3.
• Bé đọc to, ứng dụng nghe và chấm. Máy không nghe được giọng nói thì bài đọc chuyển sang dạng chọn đáp án.
• Trả lời sai, ứng dụng đọc đáp án đúng để bé học theo.

BỐ MẸ THEO DÕI TỪ XA
• Xem từng câu bé vừa làm: đề bài, đáp án, bé trả lời gì, đúng hay sai.
• Xem tổng giờ chơi trong ngày, ứng dụng nào dùng bao lâu, số lần hết giờ.
• Đổi số phút, số bài, trình độ, dạng bài. Máy của bé nhận thay đổi trong khoảng 30 giây.
• Cho bé chơi thêm một lượt không cần làm bài khi cần.
• Xem màn hình máy Android của bé ngay lúc đó để biết bé đang xem gì. Máy của bé hiện thông báo trong lúc bố mẹ xem.
• Xem máy Android của bé đang ở đâu, mở ngay trong ứng dụng bản đồ. Máy của bé hiện thông báo trong lúc bố mẹ xem vị trí.
• Quản lý nhiều bé trong một tài khoản, và mỗi bé dùng được nhiều máy (điện thoại, máy tính bảng).

AN TOÀN CHO BÉ
• Chỉ người có mã PIN mới vào được khu vực bố mẹ trên máy của bé.
• Bé không tự gỡ được ứng dụng khi bố mẹ bật quyền chống gỡ.
• Mất mạng thì máy của bé vẫn giữ cài đặt gần nhất và khoá như thường.
• Chặn trang web người lớn bằng bộ lọc miễn phí CleanBrowsing (Android) hoặc bộ lọc có sẵn của Apple (iPhone). Google và YouTube chỉ hiện kết quả an toàn.
• Nút "Làm thử câu hỏi" cho bố mẹ xem trước bài của từng lớp, không cần tài khoản.

QUYỀN RIÊNG TƯ
• Không quảng cáo, không bán dữ liệu, không dùng công cụ theo dõi của bên thứ ba.
• Máy chủ chỉ giữ báo cáo mới nhất trong ngày của mỗi máy, không lưu lịch sử.
• Ứng dụng không ghi âm. Giọng đọc của bé do bộ nhận giọng nói của điện thoại xử lý.
• Ảnh màn hình và vị trí chỉ được gửi khi bố mẹ đang xem, và máy của bé luôn hiện thông báo lúc đó.
• Xoá tài khoản và toàn bộ dữ liệu bất cứ lúc nào, ngay trong ứng dụng.

LƯU Ý
Đây là ứng dụng giám sát dành cho bố mẹ. Máy của bé luôn hiện thông báo cho biết máy đang được giám sát. Để tính giờ và khoá màn hình, ứng dụng cần các quyền Truy cập dữ liệu sử dụng, Hiển thị trên ứng dụng khác và Quản trị thiết bị trên máy của bé. Muốn xem màn hình từ xa thì bật thêm Hỗ trợ tiếp cận; ứng dụng chỉ dùng quyền này để chụp màn hình lúc bố mẹ đang xem. Muốn xem vị trí thì cấp thêm quyền Vị trí (chọn "Cho phép mọi lúc"); vị trí chỉ được lấy lúc bố mẹ đang xem. Ứng dụng không dùng các quyền này vào việc gì khác.
Máy Xiaomi, Oppo, Vivo, Realme cần bật thêm "Tự khởi chạy" để ứng dụng chạy nền ổn định.

Chính sách quyền riêng tư: https://quanlybe.vi-sos.com/chinh-sach-quyen-rieng-tu
Liên hệ: vinbsgroup@gmail.com
```

**Đồ hoạ:** tải icon, ảnh bìa và 8 ảnh màn hình ở mục 0 vào phần "Điện thoại". Không bắt buộc ảnh máy tính bảng.

**Danh mục và liên hệ** (Store settings):

| Ô | Điền |
|---|---|
| Danh mục | Nuôi dạy con (Parenting) |
| Thẻ | Nuôi dạy con, Giáo dục |
| Email | vinbsgroup@gmail.com |
| Trang web | https://quanlybe.vi-sos.com/chinh-sach-quyen-rieng-tu (không bắt buộc) |

## 4. Nội dung ứng dụng (App content)

### Chính sách quyền riêng tư

```
https://quanlybe.vi-sos.com/chinh-sach-quyen-rieng-tu
```

### Quyền truy cập ứng dụng (App access)

Chọn "Tất cả hoặc một số chức năng bị hạn chế", thêm một bộ hướng dẫn. Tên: `Parent account`. Email và
mật khẩu lấy trong tệp tài khoản thử ở mục 0. Phần hướng dẫn viết tiếng Anh cho người duyệt (khoảng 3.000 ký
tự; nếu ô không nhận hết thì bỏ hai phần VIEWING..., vì các khai báo Hỗ trợ tiếp cận và vị trí đã tả lại):

```
The app needs a parent account. The account above already has one child profile, "Bé Na".

PARENT'S PHONE
1. Open the app, tap "Đây là máy của bố mẹ" (This is the parent's phone).
2. Tap "Tôi đã có tài khoản" (I already have an account), enter the email and password, tap "Đăng nhập" (Sign in).
3. The "Các bé" (Children) tab at the bottom shows "Bé Na". Tap it to see the settings and the child's devices.
4. Under "Thiết bị của bé" (Child's devices), tap "Thêm máy" (Add device). The 8-character link code works once, for 15 minutes.

CHILD'S PHONE (a second device)
5. Open the app, tap "Đây là máy của bé" (This is the child's phone), enter the code, create a 4-digit parent PIN.
6. Grant the permissions the app lists: usage access, display over other apps, notifications. The others are optional: "Không giới hạn pin" (no battery restriction), "Chống gỡ ứng dụng" (device admin, prevents uninstall), "Chặn web người lớn" (adult web filter), "Cho bố mẹ xem màn hình" (view screen) and "Vị trí" (location).
7. On the parent's phone, turn on "Giám sát giờ chơi" (Supervise play time) for Bé Na.
8. On the child's phone, use any game or video app. After 15 minutes a lock screen appears. Tap "Bắt đầu làm bài" (Start exercises) and answer 3 exercises to unlock another 15 minutes.

VIEWING THE CHILD'S SCREEN (Android 11+, optional)
9. On the child's phone, open "Dành cho bố mẹ" (For parents) with the PIN > "Quyền của ứng dụng" (App permissions) > "Cho bố mẹ xem màn hình" (Let parents view the screen) > "Bật" (Turn on). Read the disclosure, tap "Đồng ý" (Agree), then turn on "VinBS Kids: cho bố mẹ xem màn hình" in Accessibility settings.
10. On the parent's phone, open Bé Na and, under the child's device, tap "Xem màn hình" (View screen). The first screenshot arrives within about 30 seconds, then one every few seconds. The child's notification shows "Bố mẹ đang xem màn hình máy này" (A parent is viewing this screen). Leaving the page stops the capture.

VIEWING THE CHILD'S LOCATION (optional)
11. On the child's phone, open "Dành cho bố mẹ" (For parents) with the PIN > "Quyền của ứng dụng" (App permissions) > "Vị trí" (Location) > "Cho phép" (Allow). Read the disclosure, tap "Đồng ý" (Agree), then choose "Allow all the time" in the Android permission screen.
12. On the parent's phone, open Bé Na and, under the child's device, tap "Xem đang ở đâu" (Where is it now). The coordinates appear within about 30 seconds; "Mở trong bản đồ" (Open in maps) opens them in a maps app. The child's notification shows "Bố mẹ đang xem vị trí máy này" (A parent is viewing this location). Leaving the page stops location updates.

ACCOUNT DELETION
The "Cài đặt" (Settings) tab at the bottom of the parent's screen has "Xoá tài khoản" (Delete account). It is also available on the web: https://quanlybe.vi-sos.com/xoa-tai-khoan

SIGN IN WITH GOOGLE (optional)
The sign-in screen also offers "Tiếp tục với Google" (Continue with Google). The test account above uses email and password.

WITHOUT A SECOND DEVICE
Tap "Làm thử câu hỏi" (Try questions) on the first screen to try the exercises. No account needed.

The parent's area on the child's phone ("Dành cho bố mẹ") opens with the 4-digit PIN created in step 5.
```

### Quảng cáo

Không, ứng dụng không có quảng cáo.

### Xếp hạng nội dung (Content rating)

- Email: vinbsgroup@gmail.com. Loại ứng dụng: **Tiện ích, năng suất, giao tiếp hoặc loại khác**.
- Trả lời **Không** cho mọi câu về bạo lực, tình dục, ngôn ngữ, chất kích thích, cờ bạc, nội dung kinh dị.
- Người dùng tương tác hoặc trao đổi nội dung với nhau: **Không**. Bố mẹ chỉ xem dữ liệu của bé nhà mình.
- Chia sẻ vị trí hiện tại của người dùng với người dùng khác: **Có**. Bố mẹ xem được vị trí máy của bé, chỉ lúc
  bố mẹ đang mở trang Vị trí. Trả lời Không ở đây là khai sai, vì người duyệt sẽ thấy quyền vị trí.
- Mua hàng số: **Không**. Truy cập internet không giới hạn: **Không**.
- Kết quả dự kiến: mọi lứa tuổi (3+), có thể kèm dòng "Chia sẻ vị trí".

### Đối tượng mục tiêu (Target audience)

- Nhóm tuổi: **5 tuổi trở xuống, 6–8, 9–12, 18 trở lên**. Bé từ Mầm non đến Lớp 3 dùng máy để làm bài, bố mẹ
  dùng máy của mình để quản lý.
- Chọn nhóm tuổi trẻ em thì ứng dụng phải theo Chính sách Gia đình của Google. Ứng dụng đã đáp ứng: không quảng
  cáo, không SDK bên thứ ba thu thập dữ liệu, không gửi mã nhận dạng máy (AAID, IMEI, số sê-ri, MAC, SSID), có
  chính sách quyền riêng tư, bố mẹ tạo và quản lý tài khoản của bé.
- **Phải giữ nhóm 18 trở lên.** Chính sách Gia đình cấm xin quyền vị trí ở ứng dụng *chỉ* dành cho trẻ em.
  VinBS Kids dành cho cả bố mẹ và bé nên không thuộc trường hợp đó, và vị trí chỉ gửi cho bố mẹ, lúc bố mẹ đang
  xem. Nếu chỉ chọn các nhóm tuổi trẻ em thì ứng dụng sẽ bị từ chối vì quyền vị trí.
- Nếu Google vẫn từ chối vì quyền vị trí, Hỗ trợ tiếp cận hoặc nhóm tuổi, chép nguyên văn thư từ chối để sửa
  theo đúng lý do, đừng tự đổi nhóm tuổi.
- Không đăng ký chương trình "Được giáo viên chấp thuận" (Teacher Approved).

### Ứng dụng tin tức, chính phủ, tài chính, sức khoẻ

Đều chọn **Không**.

### Mã nhận dạng quảng cáo (Advertising ID)

**Không** dùng.

### An toàn dữ liệu (Data safety)

Câu hỏi chung:

| Câu hỏi | Trả lời |
|---|---|
| Có thu thập hoặc chia sẻ dữ liệu người dùng không? | Có |
| Mọi dữ liệu đều mã hoá khi truyền đi? | Có (HTTPS) |
| Người dùng yêu cầu xoá dữ liệu được không? | Có. Đường dẫn: https://quanlybe.vi-sos.com/xoa-tai-khoan |
| Ứng dụng có cho tạo tài khoản không? | Có. Cách tạo: **Tên người dùng và mật khẩu**, và **OAuth** (Đăng nhập bằng Google) |
| Đường liên kết để yêu cầu xoá tài khoản | https://quanlybe.vi-sos.com/xoa-tai-khoan |
| Xoá một phần dữ liệu mà không xoá tài khoản? | Có: bố mẹ xoá từng bé hoặc gỡ từng máy ngay trong ứng dụng |

Loại dữ liệu cần tích. Mọi loại đều: **thu thập, không chia sẻ, không xử lý tạm thời, bắt buộc**.

| Nhóm | Loại | Mục đích |
|---|---|---|
| Thông tin cá nhân | Địa chỉ email | Quản lý tài khoản; Chức năng ứng dụng |
| Thông tin cá nhân | Tên (tên của bé do bố mẹ nhập) | Chức năng ứng dụng |
| Thông tin cá nhân | Mã nhận dạng người dùng (mã tài khoản) | Quản lý tài khoản |
| Hoạt động trong ứng dụng | Ứng dụng đã cài (tên và số phút của ứng dụng bị tính giờ) | Chức năng ứng dụng |
| Hoạt động trong ứng dụng | Tương tác với ứng dụng (số câu đúng, sai, số lần hết giờ, giờ chơi) | Chức năng ứng dụng |
| Hoạt động trong ứng dụng | Nội dung khác do người dùng tạo (câu trả lời của bé) | Chức năng ứng dụng |
| Ảnh và video | Ảnh (ảnh chụp màn hình máy của bé, chỉ khi bố mẹ đang xem) | Chức năng ứng dụng |
| Vị trí | Vị trí chính xác (của máy của bé, chỉ khi bố mẹ đang xem) | Chức năng ứng dụng |

Hai loại **Ảnh** và **Vị trí** chọn **không bắt buộc** (người dùng chọn có dùng hay không), vì bố mẹ phải tự
bật quyền xem màn hình và quyền vị trí trên máy của bé. Ảnh lưu trên máy chủ tới khi bố mẹ đóng trang, tối đa
5 phút; vị trí chỉ giữ điểm mới nhất, không lưu lịch sử. Không tích "xử lý tạm thời".

Không tích: vị trí gần đúng, tài chính, sức khoẻ, tin nhắn, video, tệp, lịch, danh bạ, lịch sử duyệt web, mã
nhận dạng thiết bị, thông tin hiệu suất, **âm thanh**. Bộ lọc web là DNS riêng tư do bố mẹ đặt trong Cài đặt của máy: máy
hỏi thẳng CleanBrowsing, ứng dụng không nhận các trang bé mở, chỉ biết bộ lọc có đang bật không. Ứng dụng không ghi âm và không gửi âm thanh lên máy
chủ của mình; giọng nói do bộ nhận giọng nói của hệ thống xử lý, đã nói rõ trong chính sách quyền riêng tư.

Đăng nhập bằng Google không thêm loại dữ liệu mới: ứng dụng chỉ nhận email và mã tài khoản Google, đã khai ở
"Địa chỉ email" và "Mã nhận dạng người dùng".

Nhà cung cấp hosting (lưu trữ) và Resend (chuyển thư quên mật khẩu tới email của bố mẹ) chỉ xử lý hộ nên không
tính là "chia sẻ" theo định nghĩa của Google.

### Quyền dịch vụ chạy trên nền trước (Foreground service)

Chọn **Special use** (sử dụng đặc biệt). Phần mô tả:

```
VinBS Kids is a parental control app (declared with isMonitoringTool = child_monitoring). On the child's device, a foreground service with a persistent notification starts once the parent links the device to their account. While supervision is on, it must run continuously to:
1. measure how long time-limited apps (games and video) stay in the foreground, using UsageStatsManager;
2. show a full-screen lock immediately when the time limit set by the parent is reached;
3. receive settings changes from the parent's account about every 30 seconds.
While supervision is off, it only waits for the parent's command. It stops when the device is unlinked.

Impact if deferred or interrupted: the child keeps playing past the parent's limit and the lock does not appear. WorkManager and JobScheduler cannot measure foreground time continuously or show the lock at the exact moment the limit is reached.
```

Dịch vụ còn khai thêm loại **Location** (`FOREGROUND_SERVICE_TYPE_LOCATION`), chỉ dùng khi bố mẹ đang mở trang
Vị trí, để lấy vị trí máy của bé lúc màn hình tắt. Nếu Play Console hỏi riêng loại Location, mô tả:

```
The location foreground-service type is used only while the parent has the "Location" page open, to get the child device's location (via the system LocationManager) and send it to the parent, even when the child's screen is off. It is not used at any other time. The child's device shows a persistent notice while this happens.
```

Video: quay theo kịch bản ở mục 7, tải lên YouTube ở chế độ **Không công khai**, dán đường dẫn vào ô video.

### Quyền vị trí, kể cả khi chạy nền (Location + background location)

Play Console > Nội dung ứng dụng > Quyền vị trí. Ứng dụng xin `ACCESS_FINE_LOCATION`, `ACCESS_COARSE_LOCATION`
và `ACCESS_BACKGROUND_LOCATION`. Trang này có ba ô, mỗi ô chữ tối đa 500 ký tự. Điền tiếng Anh cho người duyệt.

**Chức năng của ứng dụng** (436/500):

```
VinBS Kids is a parental control app (isMonitoringTool = child_monitoring). Parents install it on their own phone and on their child's phone. When the child has played games or watched videos for the time the parent set, the screen locks and the child answers short reading or math exercises to unlock. From their own phone, parents see play time and answers, change settings, view the child's screen and see where the child's phone is.
```

**Quyền truy cập thông tin vị trí** (464/500):

```
Feature "Xem đang ở đâu" (Where is it now): the parent opens this page on their own phone to see where the child's phone is. While it is open, the child's phone sends its location every few seconds and shows the notice "Bố mẹ đang xem vị trí máy này". Background location is needed because the child's phone is usually in a pocket or bag with the screen off and the app closed. Location is collected only while the parent is viewing; only the latest point is kept.
```

**Video hướng dẫn:** đã quay sẵn trên máy ảo, bản 1.3.1 (5): `4-Video/video-vi-tri-nen.mp4` (27,9 giây, chú thích
tiếng Anh cho người duyệt). Tải lên YouTube, phần Chế độ hiển thị chọn **Không công khai**, dán đường dẫn vào ô.

### Quyền Hỗ trợ tiếp cận (Accessibility API)

Play Console > Nội dung ứng dụng > Hỗ trợ tiếp cận. Ứng dụng **không phải** công cụ hỗ trợ tiếp cận
(`isAccessibilityTool` không bật). Phần mô tả:

```
VinBS Kids is a parental control app (declared with isMonitoringTool = child_monitoring). Its accessibility service, "VinBS Kids: cho bố mẹ xem màn hình", is optional. The parent enables it on the child's device only after an in-app disclosure that explains what is captured, where it goes and how long it is kept, and that the parent must accept by tapping "Đồng ý" (Agree).

The service only calls AccessibilityService.takeScreenshot() (canTakeScreenshot = true). It receives no accessibility events, does not retrieve window content (canRetrieveWindowContent = false) and performs no actions on the device.

A screenshot is taken only while the parent has the "View screen" page open on their own phone, about every 4 seconds. It is sent over HTTPS to our server for the parent to see. The server keeps only the latest screenshot and deletes it when the parent closes the page, or after at most 5 minutes. While the parent is viewing, the persistent notification on the child's device says "Bố mẹ đang xem màn hình máy này" (A parent is viewing this screen).
```

Video: quay theo kịch bản thứ hai ở mục 7.

### Các khai báo khác có thể hiện ra

- **Ứng dụng giám sát (stalkerware):** ứng dụng đã khai báo `isMonitoringTool`. Đáp ứng yêu cầu: không ẩn icon,
  luôn có thông báo khi giám sát, mô tả nói rõ là ứng dụng để bố mẹ giám sát con.
- **Xoá tài khoản:** đường dẫn https://quanlybe.vi-sos.com/xoa-tai-khoan, và trong ứng dụng: mục "Cài đặt" ở
  thanh dưới màn chính của bố mẹ > Xoá tài khoản.

## 5. Thử nghiệm kín (Closed testing)

1. Thử nghiệm > Thử nghiệm kín > Tạo bản phát hành. Lần đầu, chọn để Google quản lý và bảo vệ khoá ký
   ứng dụng (mặc định).
2. Tải AAB lên. Tên bản phát hành: `1.3.1 (5)`. Ghi chú phát hành:

```
<vi-VN>
Bản đầu tiên trên Google Play:
• Hết giờ chơi game, xem video thì màn hình khoá, bé làm bài để chơi tiếp.
• Ba dạng bài đọc số, đọc chữ, phép tính, từ Mầm non đến Lớp 3.
• Bố mẹ xem giờ chơi và từng câu bé trả lời từ máy của mình.
• Xem màn hình và vị trí máy Android của bé. Mỗi bé dùng được nhiều máy.
• Chặn web người lớn bằng bộ lọc miễn phí CleanBrowsing.
• Đăng nhập nhanh bằng tài khoản Google.
• Quên mật khẩu thì nhận thư để đặt mật khẩu mới.
</vi-VN>
```

3. Người thử: tạo danh sách email (ít nhất 12 tài khoản Gmail), quốc gia Việt Nam, gửi đi duyệt.
4. Duyệt xong, gửi người thử đường dẫn tham gia kèm lời nhắn:

```
Chào anh/chị, nhờ anh/chị thử giúp ứng dụng VinBS Kids trong 14 ngày:
1. Mở đường dẫn này bằng tài khoản Gmail đã gửi cho em, bấm "Trở thành người thử nghiệm": <đường dẫn>
2. Cài VinBS Kids từ Google Play theo đường dẫn ở trang đó.
3. Giữ ứng dụng trên máy đủ 14 ngày và mở vài lần. Có máy của con thì cài thêm và làm theo hướng dẫn trong ứng dụng.
Thấy lỗi hay khó hiểu chỗ nào, anh/chị nhắn em nhé. Cảm ơn anh/chị!
```

5. Đếm đủ 14 ngày kể từ khi có 12 người đã tham gia. Ghi lại lỗi và góp ý để trả lời ở mục 6.

## 6. Xin phát hành chính thức (Production)

Bảng điều khiển > Xin quyền truy cập bản phát hành chính thức. Trả lời trung thực về cách đã thử: số người,
họ dùng thế nào, góp ý nhận được, đã sửa gì. Sau khi được duyệt:

1. Bản phát hành chính thức > Tạo bản phát hành, chọn lại AAB đã thử (hoặc AAB mới có số bản lớn hơn).
2. Quốc gia: Việt Nam. Gửi duyệt. Ứng dụng có quyền nhạy cảm có thể phải chờ hơn một tuần.

## 7. Kịch bản video cho khai báo dịch vụ chạy nền

Quay màn hình máy của bé bằng chức năng quay màn hình sẵn có, khoảng 60 giây, không cần lời:

1. Kéo thanh thông báo xuống: thấy thông báo thường trực "Còn … phút chơi" của VinBS Kids.
2. Mở một game hoặc ứng dụng video, chơi vài giây.
3. Hết giờ: màn che hiện lên trên game, thông báo đổi thành "Hết giờ chơi. Làm bài để chơi tiếp". Lượt chơi
   ngắn nhất là 15 phút, nên bắt đầu quay khi thông báo báo còn 1 phút.
4. Bấm "Bắt đầu làm bài", làm đúng 3 bài, bấm "Chơi tiếp", game mở lại.

### Video cho khai báo vị trí nền

Đã có: `4-Video/video-vi-tri-nen.mp4`, quay trên hai máy ảo Android 14 với máy chủ thử, tài khoản thử và vị trí giả
(Hồ Hoàn Kiếm). Kịch bản dưới đây để quay lại khi giao diện đổi.

Google muốn **dưới 30 giây**, phải thấy rõ hộp thoại công bố trước khi Android hỏi quyền. Cần hai máy; bắt đầu
quay khi máy của bé đã ở trang "Quyền của ứng dụng" (nhập PIN trước khi quay), rồi ghép hai đoạn:

1. (0–10 giây) Máy của bé: bấm "Vị trí" > "Cho phép". Hộp thoại "Vị trí" hiện ra: dừng 4–5 giây cho đọc được,
   bấm "Đồng ý".
2. (10–15 giây) Ở màn hình quyền của Android, chọn "Cho phép mọi lúc".
3. (15–25 giây) Máy của bố mẹ: mở bé, bấm "Xem đang ở đâu", chờ toạ độ hiện ra.
4. (25–30 giây) Máy của bé: kéo thanh thông báo xuống, thấy "Bố mẹ đang xem vị trí máy này".

### Video cho khai báo Hỗ trợ tiếp cận

Cần hai máy, khoảng 60–90 giây. Quay màn hình máy của bé, rồi quay màn hình máy của bố mẹ, ghép lại:

1. Máy của bé: "Dành cho bố mẹ" > nhập PIN > "Quyền của ứng dụng" > "Cho bố mẹ xem màn hình" > "Bật".
2. Dừng lại vài giây ở hộp thoại giải thích để đọc được, bấm "Đồng ý".
3. Trong Hỗ trợ tiếp cận, bật "VinBS Kids: cho bố mẹ xem màn hình", xác nhận.
4. Máy của bố mẹ: mở bé, bấm "Xem màn hình" dưới tên máy, chờ ảnh hiện lên.
5. Máy của bé: kéo thanh thông báo xuống, thấy "Bố mẹ đang xem màn hình máy này".
6. Máy của bố mẹ: quay lại. Máy của bé: thông báo trở lại như cũ.

## 8. Mỗi lần cập nhật

1. Tăng `version` trong `pubspec.yaml`, ví dụ từ `1.3.1+5` lên `1.3.2+6`.
2. Build AAB theo lệnh ở mục 0, chép vào `1-Tai-len-CH-Play` với tên mới, tải lên Thử nghiệm hoặc Bản phát hành chính thức, viết ghi chú phát hành.
3. Đổi giao diện thì vẽ lại ảnh và cập nhật trang thông tin.
