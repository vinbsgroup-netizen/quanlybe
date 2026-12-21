import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../exercises/exercise.dart';

bool get onIOS => defaultTargetPlatform == TargetPlatform.iOS;

typedef ExerciseTally = ({int right, int wrong});

/// Trạng thái do phần native (Android/iOS) trả về.
class GuardStatus {
  const GuardStatus({
    required this.linked,
    required this.childName,
    required this.active,
    required this.locked,
    required this.remaining,
    required this.sessionMinutes,
    required this.requiredCount,
    required this.level,
    required this.kinds,
    required this.results,
    required this.guardSettings,
    required this.settingsGate,
    required this.locksToday,
    required this.usageToday,
    required this.permissions,
  });

  factory GuardStatus.fromMap(Map<Object?, Object?> map) => GuardStatus(
    linked: map['linked'] as bool,
    childName: map['childName'] as String? ?? '',
    active: map['active'] as bool,
    locked: map['locked'] as bool,
    remaining: switch (map['remainingMs']) {
      final int ms => Duration(milliseconds: ms),
      _ => null,
    },
    sessionMinutes: map['sessionMinutes'] as int,
    requiredCount: map['requiredCount'] as int,
    level: parseLevel(map['level']),
    kinds: parseKinds(map['kinds']),
    results: parseTallies(map['results']),
    guardSettings: map['guardSettings'] as bool? ?? false,
    settingsGate: map['gate'] == 'settings',
    locksToday: map['locksToday'] as int? ?? 0,
    usageToday: [
      for (final item
          in (map['usageToday'] as List<Object?>? ?? const []).cast<Map<Object?, Object?>>())
        (label: item['label'] as String, time: Duration(milliseconds: item['ms'] as int)),
    ],
    permissions: (map['permissions'] as Map<Object?, Object?>).cast<String, bool>(),
  );

  /// Máy này đã gắn với một tài khoản con.
  final bool linked;
  final String childName;

  /// Tài khoản quản trị đã kích hoạt. Chưa kích hoạt thì không tính giờ và không khoá gì cả.
  final bool active;
  final bool locked;

  /// iOS không cho ứng dụng biết đã dùng bao lâu, nên ở đó giá trị này là null.
  final Duration? remaining;
  final int sessionMinutes;
  final int requiredCount;
  final Level level;
  final Set<ExerciseKind> kinds;

  /// Kết quả làm bài trong ngày.
  final Map<ExerciseKind, ExerciseTally> results;
  final bool guardSettings;

  /// Bé vừa bị chặn khi mở phần Cài đặt của máy.
  final bool settingsGate;
  final int locksToday;
  final List<({String label, Duration time})> usageToday;
  final Map<String, bool> permissions;

  Duration get playedToday => usageToday.fold(Duration.zero, (sum, item) => sum + item.time);

  /// Các quyền mà thiếu thì không giám sát được.
  static const _required = {'usage', 'overlay', 'screenTime', 'apps'};

  bool get ready => permissions.entries.every((p) => p.value || !_required.contains(p.key));
}

class InstalledApp {
  InstalledApp.fromMap(Map<Object?, Object?> map)
    : package = map['package'] as String,
      label = map['label'] as String,
      kind = map['kind'] as String,
      counted = map['counted'] as bool,
      icon = map['icon'] as Uint8List?;

  final String package;
  final String label;
  final String kind;
  final Uint8List? icon;
  bool counted;
}

/// Cầu nối sang dịch vụ giám sát viết bằng Kotlin (Android) và Swift (iOS).
class GuardBridge {
  const GuardBridge();

  static const _channel = MethodChannel('quanlybe/guard');

  Future<GuardStatus> status() async =>
      GuardStatus.fromMap((await _channel.invokeMapMethod<Object?, Object?>('getStatus'))!);

  /// [ready] báo rằng bố mẹ đã đặt PIN và cấp quyền xong trên máy này.
  Future<void> configure({bool? ready, bool? guardSettings}) =>
      _channel.invokeMethod('configure', {'ready': ?ready, 'guardSettings': ?guardSettings});

  /// Gắn máy này với tài khoản con có [code]. Lỗi trả về là [PlatformException] kèm lời giải thích.
  Future<void> link(String server, String code) =>
      _channel.invokeMethod('link', {'server': server, 'code': code});

  Future<void> unlink() => _channel.invokeMethod('unlink');

  /// Gửi báo cáo và lấy cài đặt mới ngay. Mất mạng thì bỏ qua, giữ cài đặt cũ.
  Future<void> sync() => _channel.invokeMethod('sync');

  /// Câu hỏi và câu trả lời được gửi cho tài khoản quản trị xem.
  Future<void> recordQuestion(Exercise exercise) => _channel.invokeMethod('recordQuestion', {
    'kind': exercise.kind.name,
    'text': exercise.summary,
    'solution': exercise.solution,
  });

  Future<void> recordResult(ExerciseKind kind, {required bool correct, String? given}) => _channel
      .invokeMethod('recordResult', {'kind': kind.name, 'correct': correct, 'given': ?given});

  /// Cho bé thêm một lượt chơi.
  Future<void> grantSession() => _channel.invokeMethod('grantSession');

  Future<void> openPermission(String kind) => _channel.invokeMethod('openPermission', kind);

  // --- Chỉ Android ---

  /// Số bản dựng đang cài, là phần sau dấu + của `version` trong pubspec.yaml.
  Future<int> buildNumber() async => (await _channel.invokeMethod<int>('buildNumber'))!;

  /// Tải bản mới rồi mở hộp thoại cài của Android. Lỗi trả về là [PlatformException] kèm lời giải thích.
  Future<void> installUpdate(String url) => _channel.invokeMethod('installUpdate', url);

  Future<void> allowSettings() => _channel.invokeMethod('allowSettings');

  Future<void> clearGate() => _channel.invokeMethod('clearGate');

  /// Lùi ứng dụng xuống nền, để lộ lại game hoặc video đang mở trước đó.
  Future<void> leave() => _channel.invokeMethod('leave');

  Future<void> goHome() => _channel.invokeMethod('goHome');

  /// Mở toạ độ trong ứng dụng bản đồ của máy bố mẹ. Trả về false nếu máy không có ứng dụng bản đồ.
  Future<bool> openMap(double lat, double lng, String label) async =>
      (await _channel.invokeMethod<bool>('openMap', {'lat': lat, 'lng': lng, 'label': label})) ??
      false;

  Future<List<InstalledApp>> listApps() async => [
    for (final item in (await _channel.invokeListMethod<Map<Object?, Object?>>('listApps'))!)
      InstalledApp.fromMap(item),
  ];

  Future<void> setAppCounted(String package, bool counted) =>
      _channel.invokeMethod('setAppCounted', {'package': package, 'counted': counted});

  // --- Chỉ iOS ---

  /// Mở bảng chọn ứng dụng của Apple. Trả về số mục đã chọn.
  Future<int> pickApps() async => (await _channel.invokeMethod<int>('pickApps'))!;
}

// Dùng chung cho dữ liệu từ phần native và từ máy chủ.

Level parseLevel(Object? name) => Level.values.asNameMap()[name] ?? Level.grade1;

Set<ExerciseKind> parseKinds(Object? names) {
  final kinds = {
    if (names is List)
      for (final name in names) ?ExerciseKind.values.asNameMap()[name],
  };
  return kinds.isEmpty ? ExerciseKind.values.toSet() : kinds;
}

Map<ExerciseKind, ExerciseTally> parseTallies(Object? tallies) => {
  for (final kind in ExerciseKind.values)
    kind: switch (tallies is Map ? tallies[kind.name] : null) {
      [final int right, final int wrong] => (right: right, wrong: wrong),
      _ => (right: 0, wrong: 0),
    },
};
