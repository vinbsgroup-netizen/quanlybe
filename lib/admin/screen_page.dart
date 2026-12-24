import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';

import '../theme.dart';
import 'admin_state.dart';
import 'child_account.dart';
import 'children_page.dart';

/// Xem màn hình máy Android của bé. Khi trang này đang mở, máy của bé gửi ảnh mới mỗi vài giây và
/// thông báo trên máy của bé ghi rằng bố mẹ đang xem.
class ScreenPage extends StatefulWidget {
  const ScreenPage({super.key, required this.admin, required this.deviceId});

  final AdminState admin;
  final int deviceId;

  @override
  State<ScreenPage> createState() => _ScreenPageState();
}

class _ScreenPageState extends State<ScreenPage> {
  static const _every = Duration(seconds: 3);

  /// Máy của bé gửi ảnh mỗi 4 giây. Ảnh cũ hơn mức này nghĩa là máy đã tắt màn hình hoặc mất mạng.
  static const _stale = Duration(seconds: 20);

  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _asking = false;
  ScreenShot? _shot;
  Uint8List? _image;
  String? _problem;

  @override
  void initState() {
    super.initState();
    // Bố mẹ rời ứng dụng thì thôi xem, để máy của bé không gửi ảnh khi không ai nhìn.
    _lifecycle = AppLifecycleListener(onShow: _start, onHide: _stop);
    _start();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _stop();
    super.dispose();
  }

  void _start() {
    _timer?.cancel();
    _timer = Timer.periodic(_every, (_) => _ask());
    _ask();
  }

  void _stop() {
    if (_timer == null) return;
    _timer!.cancel();
    _timer = null;
    widget.admin.stopWatching(widget.deviceId);
  }

  Future<void> _ask() async {
    if (_asking) return;
    _asking = true;
    try {
      final shot = await widget.admin.watchScreen(widget.deviceId, after: _shot?.takenAt);
      if (!mounted || _timer == null) return;
      setState(() {
        _problem = null;
        if (shot == null) return;
        _shot = shot;
        if (shot.image case final image?) _image = image;
      });
    } on AdminException catch (error) {
      if (mounted) setState(() => _problem = error.message);
    } finally {
      _asking = false;
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.admin,
    builder: (context, _) {
      final device = widget.admin.findDevice(widget.deviceId);
      return Scaffold(
        appBar: AppBar(
          title: Text(device == null ? 'Màn hình của bé' : 'Màn hình · ${device.label}'),
        ),
        body: SafeArea(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (_problem case final problem?) ProblemNote(problem),
              Expanded(child: _image == null ? _Waiting(device) : _screen(_image!, _shot!)),
            ],
          ),
        ),
      );
    },
  );

  Widget _screen(Uint8List image, ScreenShot shot) {
    final at = shot.takenAt;
    String two(int value) => '$value'.padLeft(2, '0');
    final time = '${at.hour}:${two(at.minute)}:${two(at.second)}';
    final stale = DateTime.now().difference(at) > _stale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: InteractiveViewer(
            maxScale: 4,
            child: Center(
              // Viền và bóng để ảnh nền trắng không lẫn vào trang của bố mẹ.
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                child: Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: Palette.ink, width: 6),
                    boxShadow: const [
                      BoxShadow(color: Color(0x33000000), blurRadius: 16, offset: Offset(0, 6)),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.memory(
                      image,
                      gaplessPlayback: true,
                      semanticLabel: 'Màn hình máy của bé lúc $time',
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: Text(
            [
              [?shot.app, 'lúc $time'].join(', '),
              if (stale) 'Ảnh cũ: máy của bé đang tắt màn hình hoặc mất mạng.',
            ].join('\n'),
            style: TextStyle(fontSize: 16, color: stale ? Palette.coral : Palette.muted),
          ),
        ),
      ],
    );
  }
}

/// Chưa có ảnh nào: giải thích máy của bé còn thiếu gì.
class _Waiting extends StatelessWidget {
  const _Waiting(this.device);

  final ChildDevice? device;

  @override
  Widget build(BuildContext context) {
    final (waiting, text) = switch (device?.report?.screen) {
      false => (
        false,
        'Máy của bé chưa bật “Cho bố mẹ xem màn hình”. Trên máy của bé, mở Quản Lý Bé, vào “Dành '
            'cho bố mẹ” > “Quyền của ứng dụng” rồi bật.',
      ),
      null => (
        false,
        'Máy của bé cần Android 11 trở lên và bản Quản Lý Bé mới nhất. iPhone không cho xem màn '
            'hình từ xa.',
      ),
      true => (
        true,
        'Đang chờ máy của bé gửi ảnh. Máy của bé cần đang sáng màn hình và có mạng. Ảnh đầu tiên '
            'có thể mất tới 30 giây.',
      ),
    };
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            if (waiting) ...[const CircularProgressIndicator(), const SizedBox(height: 24)],
            Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
          ],
        ),
      ),
    );
  }
}
