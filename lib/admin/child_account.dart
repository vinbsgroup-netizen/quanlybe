import 'dart:convert';
import 'dart:typed_data';

import '../core/guard_bridge.dart';
import '../exercises/exercise.dart';

/// Một câu hỏi máy của bé đã đưa ra.
class AskedQuestion {
  AskedQuestion.fromJson(Map<String, dynamic> json)
    : at = DateTime.fromMillisecondsSinceEpoch(json['at'] as int),
      kind = ExerciseKind.values.byName(json['kind'] as String),
      text = json['text'] as String,
      solution = json['solution'] as String,
      given = json['given'] as String?,
      correct = json['correct'] as bool?;

  final DateTime at;
  final ExerciseKind kind;
  final String text;
  final String solution;

  /// Điều bé đã đọc, đã bấm hoặc đã chọn.
  final String? given;

  /// Null nếu bé chưa trả lời.
  final bool? correct;
}

/// Số liệu trong ngày do một máy của bé gửi lên.
class ChildReport {
  ChildReport.fromJson(Map<String, dynamic> json)
    : ready = json['ready'] as bool,
      locked = json['locked'] as bool,
      remaining = _duration(json['remaining_ms']),
      played = _duration(json['played_ms']),
      locks = json['locks'] as int,
      apps = [
        for (final app in json['apps'] as List)
          (label: app['label'] as String, time: Duration(milliseconds: app['ms'] as int)),
      ],
      results = parseTallies(json['results']),
      screen = json['screen'] as bool?,
      webFilter = json['web_filter'] as bool?,
      location = json['location'] as bool?,
      questions = [
        for (final question in (json['questions'] as List).reversed)
          AskedQuestion.fromJson(question as Map<String, dynamic>),
      ];

  static Duration? _duration(Object? ms) => ms is int ? Duration(milliseconds: ms) : null;

  /// Máy của bé đã đặt PIN và cấp đủ quyền.
  final bool ready;
  final bool locked;

  /// iOS không cho biết thời gian, nên hai giá trị này có thể là null.
  final Duration? remaining;
  final Duration? played;
  final int locks;
  final List<({String label, Duration time})> apps;
  final Map<ExerciseKind, ExerciseTally> results;

  /// Máy của bé đã bật quyền cho bố mẹ xem màn hình. Null nếu máy không làm được: iPhone, Android
  /// 10 trở xuống, hoặc máy đang chạy bản VinBS Kids cũ.
  final bool? screen;

  /// Máy của bé đang chặn web người lớn. Null nếu máy không báo, như khi chạy bản cũ.
  final bool? webFilter;

  /// Máy của bé đã cấp quyền vị trí chưa. Null nếu máy chạy bản cũ.
  final bool? location;

  /// Mới nhất đứng đầu.
  final List<AskedQuestion> questions;
}

/// Ảnh màn hình một máy của bé, chụp khi bố mẹ đang xem.
class ScreenShot {
  ScreenShot.fromJson(Map<String, dynamic> json)
    : takenAt = DateTime.fromMillisecondsSinceEpoch(json['taken_at'] as int),
      app = json['app'] as String?,
      image = switch (json['image']) {
        final String data => base64Decode(data),
        _ => null,
      };

  final DateTime takenAt;

  /// Ứng dụng bé đang mở lúc chụp.
  final String? app;

  /// Null nếu đây vẫn là ảnh bố mẹ đang xem, máy chủ không gửi lại.
  final Uint8List? image;
}

/// Vị trí mới nhất một máy của bé gửi lên.
class ChildLocation {
  ChildLocation.fromJson(Map<String, dynamic> json)
    : latitude = (json['lat'] as num).toDouble(),
      longitude = (json['lng'] as num).toDouble(),
      accuracy = (json['accuracy'] as num?)?.toDouble(),
      at = DateTime.fromMillisecondsSinceEpoch(json['at'] as int);

  final double latitude;
  final double longitude;

  /// Bán kính sai số tính bằng mét, hoặc null nếu máy không cho biết.
  final double? accuracy;
  final DateTime at;
}

/// Một máy của bé. Mỗi máy tự tính giờ chơi riêng và gửi báo cáo riêng.
class ChildDevice {
  ChildDevice.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = json['name'] as String?,
      platform = json['platform'] as String?,
      grants = json['grants'] as int,
      seenAt = DateTime.tryParse(json['seen_at'] as String? ?? '')?.toLocal(),
      location = switch (json['location']) {
        final Map<String, dynamic> location => ChildLocation.fromJson(location),
        _ => null,
      },
      report = switch (json['report']) {
        final Map<String, dynamic> report => ChildReport.fromJson(report),
        _ => null,
      };

  final int id;

  /// Tên bố mẹ đặt, hoặc null thì hiện theo loại máy.
  final String? name;
  final String? platform;
  final int grants;
  final DateTime? seenAt;
  final ChildLocation? location;
  final ChildReport? report;

  /// iOS không cho chạy nền, nên iPhone của bé chỉ gửi báo cáo và nhận lệnh khi mở VinBS Kids.
  bool get isIPhone => platform == 'ios';

  String get label => name ?? (isIPhone ? 'iPhone' : 'Máy Android');

  /// Máy Android của bé gửi báo cáo mỗi 30 giây khi màn hình đang sáng.
  bool get online => seenAt != null && DateTime.now().difference(seenAt!).inSeconds < 90;

  /// Báo cáo của hôm nay, hoặc null nếu hôm nay máy chưa hoạt động.
  ChildReport? get today {
    final (seen, now) = (seenAt, DateTime.now());
    final fresh =
        seen != null && seen.year == now.year && seen.month == now.month && seen.day == now.day;
    return fresh ? report : null;
  }

  /// Máy đang thật sự tính giờ, không chỉ là bố mẹ đã bật công tắc.
  bool watching(bool active) => active && (report?.ready ?? false);

  String statusLine(bool active) {
    if (report case ChildReport(ready: false)) return 'Máy của bé chưa thiết lập xong';
    if (!active) return 'Chưa kích hoạt';
    final today = this.today;
    if (!online || today == null) {
      return isIPhone
          ? 'Đã bật, ${_ago(seenAt)}'
          : 'Máy tắt màn hình hoặc mất mạng, ${_ago(seenAt)}';
    }
    if (today.locked) return 'Đang khoá, chờ bé làm bài';
    final remaining = today.remaining;
    // Hết giờ mà không khoá nghĩa là báo cáo này gửi từ trước khi máy nhận lệnh kích hoạt.
    if (remaining == Duration.zero) return 'Đã bật, chờ máy của bé nhận lệnh';
    return remaining == null
        ? 'Đang giám sát'
        : 'Còn ${(remaining.inSeconds / 60).ceil()} phút chơi';
  }

  static String _ago(DateTime? time) {
    if (time == null) return 'chưa gửi báo cáo nào';
    final passed = DateTime.now().difference(time);
    final text = switch (passed) {
      Duration(inMinutes: < 1) => 'vừa xong',
      Duration(inHours: < 1) => '${passed.inMinutes} phút trước',
      Duration(inDays: < 1) => '${passed.inHours} giờ trước',
      _ => '${passed.inDays} ngày trước',
    };
    return 'thấy lần cuối $text';
  }
}

/// Hồ sơ một bé: cài đặt bài tập dùng chung cho mọi máy, kèm danh sách máy.
class ChildAccount {
  ChildAccount.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = json['name'] as String,
      active = json['active'] as bool,
      sessionMinutes = json['session_minutes'] as int,
      requiredCount = json['required_count'] as int,
      level = parseLevel(json['level']),
      kinds = parseKinds(json['kinds']),
      devices = [
        for (final device in json['devices'] as List? ?? const [])
          ChildDevice.fromJson(device as Map<String, dynamic>),
      ];

  final int id;
  final String name;
  final bool active;
  final int sessionMinutes;
  final int requiredCount;
  final Level level;
  final Set<ExerciseKind> kinds;
  final List<ChildDevice> devices;

  bool get linked => devices.isNotEmpty;

  /// Dòng tóm tắt cho danh sách bé: trạng thái gộp của các máy.
  String get statusLine {
    if (devices.isEmpty) return 'Chưa liên kết máy nào';
    if (!active) return 'Chưa kích hoạt. Bé chơi không giới hạn';
    final count = devices.length;
    final online = devices.where((d) => d.online).length;
    final suffix = count == 1 ? '' : ', $online/$count máy đang bật';
    return devices.any((d) => d.today?.locked ?? false)
        ? 'Đang khoá, chờ bé làm bài$suffix'
        : 'Đang giám sát$suffix';
  }

  /// Ít nhất một máy đang thật sự tính giờ.
  bool get watching => active && devices.any((d) => d.watching(active));
}
