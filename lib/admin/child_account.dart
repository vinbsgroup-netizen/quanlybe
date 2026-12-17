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

/// Số liệu trong ngày do máy của bé gửi lên.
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

  /// Mới nhất đứng đầu.
  final List<AskedQuestion> questions;
}

class ChildAccount {
  ChildAccount.fromJson(Map<String, dynamic> json)
    : id = json['id'] as int,
      name = json['name'] as String,
      active = json['active'] as bool,
      sessionMinutes = json['session_minutes'] as int,
      requiredCount = json['required_count'] as int,
      level = parseLevel(json['level']),
      kinds = parseKinds(json['kinds']),
      linked = json['linked_at'] != null,
      isIPhone = json['platform'] == 'ios',
      seenAt = DateTime.tryParse(json['seen_at'] as String? ?? '')?.toLocal(),
      report = switch (json['report']) {
        final Map<String, dynamic> report => ChildReport.fromJson(report),
        _ => null,
      };

  final int id;
  final String name;
  final bool active;
  final int sessionMinutes;
  final int requiredCount;
  final Level level;
  final Set<ExerciseKind> kinds;
  final bool linked;

  /// iOS không cho chạy nền, nên iPhone của bé chỉ gửi báo cáo và nhận lệnh khi mở Quản Lý Bé.
  final bool isIPhone;
  final DateTime? seenAt;
  final ChildReport? report;

  /// Máy Android của bé gửi báo cáo mỗi 30 giây khi màn hình đang sáng.
  bool get online => seenAt != null && DateTime.now().difference(seenAt!).inSeconds < 90;

  /// Báo cáo của hôm nay, hoặc null nếu hôm nay máy bé chưa hoạt động.
  ChildReport? get today {
    final (seen, now) = (seenAt, DateTime.now());
    final fresh =
        seen != null && seen.year == now.year && seen.month == now.month && seen.day == now.day;
    return fresh ? report : null;
  }

  /// Máy của bé đang thật sự tính giờ, không chỉ là đã bật công tắc.
  bool get watching => linked && active && (report?.ready ?? false);

  String get statusLine {
    if (!linked) return 'Chưa liên kết máy';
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
