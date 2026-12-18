# Quản Lý Bé

Ứng dụng Android và iOS cài trên máy của bé. Bé chơi game hoặc xem video đủ 15 phút thì màn hình
khoá lại. Bé đọc số, đọc chữ và làm phép tính đúng ít nhất 3 bài thì được chơi tiếp 15 phút.

Bố mẹ cài cùng ứng dụng này trên máy của mình, tạo tài khoản quản trị và giám sát từng tài khoản con
từ xa. Máy của bé chỉ bắt đầu tính giờ khi tài khoản quản trị kích hoạt.

## Tình trạng

| | Android | iOS | Máy chủ |
|---|---|---|---|
| Mã nguồn | Xong | Xong | Xong |
| Build | Được | **Chưa build lần nào**, cần máy Mac | Chạy được trên máy phát triển |
| Đã thử | Máy ảo Android 14 | Chưa thử trên iPhone | SQLite; chưa thử MySQL, chưa đưa lên mạng |

## Tài khoản

1. Trên máy của bố mẹ: chọn "Đây là máy của bố mẹ", tạo tài khoản quản trị, bấm "Thêm bé", rồi "Lấy mã
   liên kết". Mã dùng được một lần, trong 15 phút.
2. Trên máy của bé: chọn "Đây là máy của bé", nhập mã, đặt PIN, cấp quyền.
3. Trên máy của bố mẹ: bật "Giám sát giờ chơi".

Để demo nhanh, bản debug có thêm mức "1 phút" ở "Mỗi lượt chơi" khi máy chủ chạy với `APP_ENV=local`.
Bản phát hành tối thiểu 15 phút.

Từ máy của mình, bố mẹ xem được từng câu hỏi bé vừa làm, đáp án, bé trả lời gì, đúng hay sai; xem giờ
chơi trong ngày; đổi số phút, số bài, trình độ, dạng bài; cho chơi thêm một lượt không cần làm bài.

- Máy Android của bé nhận lệnh trong khoảng 30 giây khi màn hình đang sáng. iPhone chỉ nhận khi bé mở
  Quản Lý Bé.
- Mất mạng thì máy của bé giữ nguyên cài đặt gần nhất và vẫn khoá như thường.
- Gỡ liên kết trên máy của bé cần PIN. Xoá tài khoản con thì máy đó thôi bị giám sát.

## Cách hoạt động

- **Android:** dịch vụ chạy nền xem ứng dụng nào đang mở và trừ giờ. Hết giờ thì phủ màn che rồi mở
  màn làm bài. Game và ứng dụng video được chọn sẵn, bố mẹ bật thêm trình duyệt nếu cần.
- **iOS:** dùng Screen Time API của Apple. Hệ điều hành tự đếm giờ và báo cho extension dựng màn che.
  Bố mẹ phải tự chọn ứng dụng, vì Apple không cho đọc danh sách ứng dụng đã cài.
- **Bài tập:** ba dạng, bốn trình độ từ Mầm non đến Lớp 3. Máy không nghe được giọng nói thì bài đọc
  chuyển sang dạng chọn đáp án.
- **Cập nhật:** mỗi lần mở, bản Android hỏi máy chủ xem có bản mới không (tối đa một lần mỗi giờ). Có
  thì hiện thông báo kèm nút "Cập nhật" trên máy của bố mẹ và trong khu vực bố mẹ trên máy của bé. Cách
  phát hành bản mới: [server/README.md](server/README.md#phát-hành-bản-ứng-dụng-mới).
- **Làm thử:** nút "Làm thử câu hỏi" ở màn đầu cho bố mẹ làm bài của từng lớp. Không cần tài khoản hay
  máy chủ, không tính giờ, không ghi vào báo cáo.
- **Dữ liệu gửi lên máy chủ:** email của bố mẹ, tên của bé, và số liệu của ngày gần nhất: thời gian
  các ứng dụng bị tính giờ, số lần hết giờ, tối đa 30 câu hỏi gần nhất kèm câu trả lời. Giọng nói do
  bộ nhận giọng nói của Google hoặc Apple xử lý.

## Chạy trên Android

Ứng dụng cần máy chủ, xem [server/README.md](server/README.md). Mặc định nó gọi
`http://10.0.2.2:8080`, tức máy tính đang chạy máy ảo Android.

```
flutter pub get
flutter run
```

Điện thoại thật cần địa chỉ mà nó gọi tới được, ví dụ địa chỉ Wi-Fi của máy tính:

```
flutter run --dart-define=SERVER_URL=http://192.168.2.4:8080
```

Bản phát hành bắt buộc dùng https, nếu không ứng dụng sẽ không mở:

```
flutter build apk --release --dart-define=SERVER_URL=https://ten-mien-cua-ban
```

Chạy kiểm thử:

```
flutter test
cd android && gradlew :app:testDebugUnitTest
cd server && php artisan test
```

## Chạy trên iPhone

Cần máy Mac có Xcode 26.5 trở lên, CocoaPods, tài khoản Apple Developer và một iPhone hoặc iPad thật
chạy iOS 17.4 trở lên.

1. Chạy `flutter pub get`, rồi `flutter build ios --config-only`.
2. Mở `ios/Runner.xcworkspace`. Ở mục Signing & Capabilities, chọn Team cho cả bốn target: `Runner`,
   `GuardMonitor`, `GuardShield`, `GuardShieldAction`.
3. Cả bốn target phải có Family Controls và App Group `group.com.vinbs.quanlybe`. Nếu đổi tên App
   Group thì sửa cả trong `ios/Shared/PlayGuard.swift`.
4. Cắm iPhone và chạy `flutter run --release --dart-define=SERVER_URL=https://...`.

Những điểm cần thử trên iPhone, vì chưa ai chạy lần nào:

- [ ] Nhập mã liên kết, cấp quyền Thời gian sử dụng, chọn ứng dụng, rồi kích hoạt từ máy của bố mẹ.
- [ ] Chơi đủ 15 phút thì màn che hiện lên, kể cả khi đã tắt hẳn Quản Lý Bé.
- [ ] Bấm "Làm bài tập" trên màn che. Từ iOS 26.5 ứng dụng mở thẳng; bản cũ hơn thì hiện thông báo để
      chạm vào.
- [ ] Làm xong 3 bài thì màn che biến mất, và phải chơi đủ 15 phút nữa mới khoá lại.
- [ ] Sang ngày mới thì được lượt chơi mới.
- [ ] Nhận giọng nói tiếng Việt khi bé đọc bài.
- [ ] Câu hỏi và câu trả lời hiện trên máy của bố mẹ.

## Trước khi đưa lên kho ứng dụng

**Google Play**

- Bản release đang ký bằng khoá debug. Tạo khoá riêng rồi sửa `signingConfig` trong
  `android/app/build.gradle.kts`.
- Đọc chính sách về ứng dụng giám sát. Manifest đã khai báo `isMonitoringTool` là `child_monitoring`.
- Khai báo loại dịch vụ chạy nền `specialUse` trong Play Console.
- Bỏ phần tự cập nhật: quyền `REQUEST_INSTALL_PACKAGES`, `Updater.kt` và `UpdateNotice`. Google Play cấm
  ứng dụng tự cài bản mới từ nơi khác.

**App Store**

- Xin Apple cấp quyền phân phối Family Controls tại
  https://developer.apple.com/contact/request/family-controls-distribution cho ứng dụng và cả ba
  extension. Chưa được duyệt thì chỉ chạy thử được, không đưa lên App Store được.

## Giới hạn đã biết

- **Tài khoản quản trị:** chưa có chức năng lấy lại mật khẩu, vì cần dịch vụ gửi email. Email cũng
  chưa được xác minh.
- **Android:** bé biết cách vào chế độ an toàn (Safe Mode) thì tắt được giám sát. Máy Xiaomi, Oppo,
  Vivo, Realme cần bật thêm "Tự khởi chạy" và "Mở cửa sổ khi chạy nền".
- **iOS, tài khoản thường:** bé biết mật mã máy thì tắt được quyền, và Apple luôn cho xoá ứng dụng.
  Muốn chặn chắc, đăng nhập máy bằng tài khoản trẻ em trong Chia sẻ gia đình.
- **iOS:** không xem được bé đã chơi bao nhiêu phút hay còn bao nhiêu phút, vì Apple không cung cấp.
- **iOS 26.5 trở lên:** lựa chọn ứng dụng có thể hết hạn. Nếu thấy ứng dụng không còn bị tính giờ, bố
  mẹ chọn lại trong "Ứng dụng bị tính giờ".

## Cấu trúc mã nguồn

- `lib/exercises`: sinh bài tập, đọc số tiếng Việt, so khớp giọng nói.
- `lib/core`: trạng thái, mã PIN, giọng nói, cầu nối native.
- `lib/admin`: tài khoản quản trị trên máy của bố mẹ.
- `lib/features`: các màn hình trên máy của bé.
- `android/app/src/main/kotlin`: dịch vụ giám sát, màn che, quỹ giờ chơi, đồng bộ với máy chủ.
- `ios/Shared`, `ios/Runner`: giám sát và đồng bộ với máy chủ trên iOS.
- `server`: máy chủ Laravel.
- `ios/GuardMonitor`, `ios/GuardShield`, `ios/GuardShieldAction`: ba extension của Screen Time API.
