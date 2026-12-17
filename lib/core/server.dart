import 'package:flutter/foundation.dart';

/// Địa chỉ máy chủ, đặt lúc build bằng `--dart-define=SERVER_URL=https://...`.
/// Giá trị mặc định là máy tính đang chạy máy ảo Android.
const serverUrl = String.fromEnvironment('SERVER_URL', defaultValue: 'http://10.0.2.2:8080');

/// Bản phát hành phải dùng https, vì mật khẩu và báo cáo của bé đi qua đường này.
bool get serverUrlAllowed => !kReleaseMode || serverUrl.startsWith('https://');
