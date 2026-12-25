# VinBS Kids

Ứng dụng Android và iOS cài trên máy của bé. Bé chơi game hoặc xem video đủ 15 phút thì màn hình
khoá lại. Bé đọc số, đọc chữ và làm phép tính đúng ít nhất 3 bài thì được chơi tiếp 15 phút.

Bố mẹ cài cùng ứng dụng này trên máy của mình, tạo tài khoản quản trị và giám sát từng tài khoản con
từ xa. Máy của bé chỉ bắt đầu tính giờ khi tài khoản quản trị kích hoạt.

## Tình trạng

| | Android | iOS | Máy chủ |
|---|---|---|---|
| Mã nguồn | Xong | Xong | Xong |
| Build | Được, bản 1.3.1 (5) | **Chưa build lần nào**, cần máy Mac | Đang chạy tại https://quanlybe.vi-sos.com |
| Đã thử | Máy ảo Android 14, một điện thoại nubia | Chưa thử trên iPhone | SQLite trên hosting cPanel; chưa thử MySQL |
| Phát hành | Google Play: hồ sơ ở [store/play/HO-SO.md](store/play/HO-SO.md), chưa nộp. Bản tự cập nhật: tải APK lên máy chủ | App Store: chưa | |

## Tài khoản

1. Trên máy của bố mẹ: chọn "Đây là máy của bố mẹ", tạo tài khoản quản trị, bấm "Thêm bé", rồi "Lấy mã
   liên kết". Mã dùng được một lần, trong 15 phút.
2. Trên máy của bé: chọn "Đây là máy của bé", nhập mã, đặt PIN, cấp quyền.
3. Trên máy của bố mẹ: bật "Giám sát giờ chơi".

Để demo nhanh, bản debug có thêm mức "1 phút" ở "Mỗi lượt chơi" khi máy chủ chạy với `APP_ENV=local`.
Bản phát hành tối thiểu 15 phút.

Từ máy của mình, bố mẹ xem được từng câu hỏi bé vừa làm, đáp án, bé trả lời gì, đúng hay sai; xem giờ
chơi trong ngày; đổi số phút, số bài, trình độ, dạng bài; cho chơi thêm một lượt không cần làm bài; xem
màn hình máy Android của bé; xem bé đang ở đâu; xem máy của bé có đang chặn web người lớn không. Quên mật
khẩu thì bấm "Quên mật khẩu?" ở màn đăng nhập để nhận thư đặt mật khẩu mới. Trên Android, bố mẹ đăng nhập
hoặc tạo tài khoản bằng "Tiếp tục với Google" khi máy chủ đã có khoá Google (xem `server/README.md`).

- Máy Android của bé nhận lệnh trong khoảng 30 giây khi màn hình đang sáng. iPhone chỉ nhận khi bé mở
  VinBS Kids.
- Mất mạng thì máy của bé giữ nguyên cài đặt gần nhất và vẫn khoá như thường.
- Một bé liên kết được nhiều máy (ví dụ điện thoại và máy tính bảng): mỗi máy bấm “Thêm máy” lấy một mã
  riêng. Mỗi máy tự tính giờ chơi riêng và có báo cáo riêng; cài đặt bài tập dùng chung cho mọi máy.
- Gỡ liên kết trên máy của bé cần PIN. Gỡ một máy, hoặc xoá hồ sơ bé, thì máy đó thôi bị giám sát.

## Cách hoạt động

- **Android:** dịch vụ chạy nền xem ứng dụng nào đang mở và trừ giờ. Hết giờ thì phủ màn che rồi mở
  màn làm bài. Game và ứng dụng video được chọn sẵn, bố mẹ bật thêm trình duyệt nếu cần.
- **iOS:** dùng Screen Time API của Apple. Hệ điều hành tự đếm giờ và báo cho extension dựng màn che.
  Bố mẹ phải tự chọn ứng dụng, vì Apple không cho đọc danh sách ứng dụng đã cài.
- **Bài tập:** ba dạng, bốn trình độ từ Mầm non đến Lớp 3. Máy không nghe được giọng nói thì bài đọc
  chuyển sang dạng chọn đáp án.
- **Cập nhật:** mỗi lần mở, bản Android tải từ máy chủ hỏi xem có bản mới không (tối đa một lần mỗi giờ). Có
  thì hiện thông báo kèm nút "Cập nhật" trên máy của bố mẹ và trong khu vực bố mẹ trên máy của bé. Cách
  phát hành bản mới: [server/README.md](server/README.md#phát-hành-bản-ứng-dụng-mới).
- **Xem màn hình (Android 11+):** bố mẹ bật "Cho bố mẹ xem màn hình" trên máy của bé, tức một dịch vụ Hỗ trợ
  tiếp cận chỉ dùng để chụp màn hình. Khi bố mẹ mở trang "Xem màn hình", máy chủ báo cho máy của bé ở lần đồng
  bộ tới (tối đa 30 giây), rồi máy của bé gửi ảnh mỗi 4 giây và thông báo của nó ghi "Bố mẹ đang xem màn hình
  máy này". Trang hỏi lại mỗi 3 giây; thôi hỏi 30 giây thì máy của bé dừng. Máy chủ chỉ giữ ảnh mới nhất, xoá
  khi bố mẹ đóng trang hoặc sau 5 phút. iPhone không làm được vì Apple không cho chụp màn hình từ xa. Bản tải từ
  máy chủ trên Android 13+ phải "cho phép cài đặt bị hạn chế" trong trang thông tin ứng dụng trước khi bật.
- **Xem vị trí (Android):** bố mẹ cấp quyền vị trí trên máy của bé (nên chọn "Cho phép mọi lúc"). Khi bố mẹ
  mở trang "Vị trí", máy chủ báo cho máy của bé ở lần đồng bộ tới, rồi máy của bé lấy vị trí bằng
  `LocationManager` của hệ thống (không dùng SDK của Google) và gửi lên mỗi vài giây, kể cả khi màn hình tắt —
  nhờ foreground service khai thêm loại `location`. Thông báo của máy bé ghi "Bố mẹ đang xem vị trí máy này".
  Trang hỏi lại mỗi 3 giây; thôi hỏi 30 giây thì máy của bé dừng. Máy chủ chỉ giữ điểm mới nhất, không lưu
  lịch sử đường đi. Bố mẹ xem toạ độ, sai số, giờ, và bấm "Mở trong bản đồ" để mở ứng dụng bản đồ. Máy để yên
  lâu (ngủ sâu) thì vị trí có thể chậm. iPhone chưa làm.
- **Chặn web người lớn:** Android không cho ứng dụng tự đặt DNS, nên bố mẹ đặt DNS riêng tư của máy bé thành
  `family-filter-dns.cleanbrowsing.org` theo hướng dẫn trong ứng dụng. Bộ lọc chặn trang người lớn và trang vượt
  lọc trên mọi trình duyệt, ép Google, Bing, YouTube tìm kiếm an toàn. Ứng dụng chỉ kiểm tra và báo cho bố mẹ
  bộ lọc có đang bật không; khoá phần Cài đặt để bé không tự tắt. Bật VPN thì bộ lọc bị vượt qua và ứng dụng
  báo là chưa bật. iPhone dùng bộ lọc web người lớn có sẵn của Apple, tự bật khi được kích hoạt.
- **Làm thử:** nút "Làm thử câu hỏi" ở màn đầu cho bố mẹ làm bài của từng lớp. Không cần tài khoản hay
  máy chủ, không tính giờ, không ghi vào báo cáo.
- **Dữ liệu gửi lên máy chủ:** email của bố mẹ, tên của bé, và số liệu của ngày gần nhất: thời gian
  các ứng dụng bị tính giờ, số lần hết giờ, tối đa 30 câu hỏi gần nhất kèm câu trả lời, quyền xem màn hình,
  quyền vị trí và bộ lọc web có đang bật không. Ảnh màn hình và vị trí chỉ khi bố mẹ đang xem, như trên. Giọng nói do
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
cd android && gradlew :app:testDirectDebugUnitTest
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
- [ ] Chơi đủ 15 phút thì màn che hiện lên, kể cả khi đã tắt hẳn VinBS Kids.
- [ ] Bấm "Làm bài tập" trên màn che. Từ iOS 26.5 ứng dụng mở thẳng; bản cũ hơn thì hiện thông báo để
      chạm vào.
- [ ] Làm xong 3 bài thì màn che biến mất, và phải chơi đủ 15 phút nữa mới khoá lại.
- [ ] Sang ngày mới thì được lượt chơi mới.
- [ ] Nhận giọng nói tiếng Việt khi bé đọc bài.
- [ ] Câu hỏi và câu trả lời hiện trên máy của bố mẹ.

## Trước khi đưa lên kho ứng dụng

**Google Play**

Android có hai bản. Bản `direct` (mặc định) là APK tải từ máy chủ và tự cài bản mới. Bản `play` không có
quyền `REQUEST_INSTALL_PACKAGES`, không hỏi máy chủ về bản mới, vì Google Play cấm ứng dụng tự cài bản mới.

```
flutter build appbundle --release --flavor play --dart-define=SERVER_URL=https://quanlybe.vi-sos.com
```

- Tệp tải lên Play Console: `build/app/outputs/bundle/playRelease/app-play-release.aab`. Mỗi lần tải lên,
  số sau dấu `+` của `version` trong `pubspec.yaml` phải lớn hơn lần trước.
- Bản `play` ký bằng khoá tải lên khai báo trong `android/key.properties`. Tệp này và tệp khoá không bao
  giờ đưa lên git. Thiếu tệp thì AAB không được ký và Play Console từ chối.
- Toàn bộ hồ sơ đăng Play (chữ cho trang ứng dụng, câu trả lời từng mục khai báo, ảnh, các bước thử
  nghiệm kín) nằm ở [store/play/HO-SO.md](store/play/HO-SO.md). Ảnh gốc của icon: `store/icon-source.png`.
- Máy chủ có hai trang Play bắt buộc: `/chinh-sach-quyen-rieng-tu` và `/xoa-tai-khoan` (xoá tài khoản bằng
  email và mật khẩu). Ứng dụng mở trang chính sách từ màn đầu tiên, màn đăng nhập và menu tài khoản.

**App Store**

- Xin Apple cấp quyền phân phối Family Controls tại
  https://developer.apple.com/contact/request/family-controls-distribution cho ứng dụng và cả ba
  extension. Chưa được duyệt thì chỉ chạy thử được, không đưa lên App Store được.

## Giới hạn đã biết

- **Tài khoản quản trị:** email chưa được xác minh lúc tạo tài khoản. Lấy lại mật khẩu cần máy chủ đã cấu
  hình gửi thư (xem `server/README.md`).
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
