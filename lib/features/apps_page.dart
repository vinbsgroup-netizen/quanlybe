import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/guard_bridge.dart';
import '../theme.dart';
import 'permissions_list.dart';

/// Chọn ứng dụng nào bị tính giờ chơi.
class AppsPage extends StatelessWidget {
  const AppsPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Ứng dụng bị tính giờ')),
    body: onIOS ? const _ApplePicker() : const _InstalledApps(),
  );
}

class _InstalledApps extends StatefulWidget {
  const _InstalledApps();

  @override
  State<_InstalledApps> createState() => _InstalledAppsState();
}

class _InstalledAppsState extends State<_InstalledApps> {
  late final GuardBridge _bridge = AppScope.read(context).bridge;
  late final Future<List<InstalledApp>> _apps = _load();

  static const _kinds = {
    'game': 'Trò chơi',
    'video': 'Video',
    'social': 'Nhắn tin, mạng xã hội, có thể có video ngắn',
    'browser': 'Trình duyệt, bé có thể xem video và chơi game trên web',
    'other': 'Khác',
  };

  Future<List<InstalledApp>> _load() async {
    final apps = await _bridge.listApps();
    final order = _kinds.keys.toList();
    return apps..sort((a, b) {
      if (a.counted != b.counted) return a.counted ? -1 : 1;
      final byKind = order.indexOf(a.kind).compareTo(order.indexOf(b.kind));
      return byKind != 0 ? byKind : a.label.toLowerCase().compareTo(b.label.toLowerCase());
    });
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _apps,
    builder: (context, snapshot) {
      if (snapshot.hasError) {
        return const Center(
          child: Text('Không đọc được danh sách ứng dụng. Mở lại trang này nhé.'),
        );
      }
      final apps = snapshot.data;
      if (apps == null) return const Center(child: CircularProgressIndicator());
      return ListView.builder(
        padding: const EdgeInsets.only(bottom: 40),
        itemCount: apps.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return const Padding(
              padding: EdgeInsets.fromLTRB(20, 4, 20, 12),
              child: Text(
                'Game và video mới cài cũng tự được tính giờ. Bật thêm trình duyệt nếu bé hay xem '
                'YouTube trên web.',
                style: TextStyle(fontSize: 16, color: Palette.muted),
              ),
            );
          }
          final app = apps[index - 1];
          final icon = app.icon;
          return SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20),
            secondary: SizedBox.square(
              dimension: 40,
              child: icon == null ? null : Image.memory(icon, gaplessPlayback: true),
            ),
            title: Text(app.label, style: const TextStyle(fontSize: 18)),
            subtitle: Text(_kinds[app.kind]!),
            value: app.counted,
            onChanged: (value) {
              _bridge.setAppCounted(app.package, value);
              setState(() => app.counted = value);
            },
          );
        },
      );
    },
  );
}

/// iOS không cho đọc danh sách ứng dụng đã cài; bố mẹ chọn qua bảng có sẵn của Apple.
class _ApplePicker extends StatefulWidget {
  const _ApplePicker();

  @override
  State<_ApplePicker> createState() => _ApplePickerState();
}

class _ApplePickerState extends State<_ApplePicker> {
  int? _count;

  Future<void> _pick() async {
    final state = AppScope.read(context);
    try {
      final count = await state.bridge.pickApps();
      if (mounted) setState(() => _count = count);
    } on PlatformException catch (error) {
      if (mounted) showGuardError(context, error);
    }
    await state.refresh();
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Chọn nhóm “Trò chơi” và “Giải trí”, hoặc chọn từng ứng dụng. Ứng dụng mới cài thuộc '
          'nhóm đã chọn cũng tự được tính giờ.',
          style: TextStyle(fontSize: 18),
        ),
        const SizedBox(height: 24),
        FilledButton(onPressed: _pick, child: const Text('Chọn ứng dụng')),
        if (_count case final count?) ...[
          const SizedBox(height: 16),
          Text('Đã chọn $count mục.', style: const TextStyle(fontSize: 18)),
        ],
      ],
    ),
  );
}
