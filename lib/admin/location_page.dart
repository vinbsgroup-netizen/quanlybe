import 'dart:async';

import 'package:flutter/material.dart';

import '../core/guard_bridge.dart';
import '../theme.dart';
import 'admin_state.dart';
import 'child_account.dart';
import 'children_page.dart';

/// Xem vị trí máy Android của bé. Khi trang này mở, máy của bé gửi vị trí mỗi vài giây — kể cả lúc
/// màn hình tắt — và thông báo trên máy của bé cho biết đang được định vị.
class LocationPage extends StatefulWidget {
  const LocationPage({super.key, required this.admin, required this.deviceId});

  final AdminState admin;
  final int deviceId;

  @override
  State<LocationPage> createState() => _LocationPageState();
}

class _LocationPageState extends State<LocationPage> {
  static const _every = Duration(seconds: 3);

  /// Máy của bé gửi vị trí mỗi 8 giây. Cũ hơn mức này nghĩa là máy đang mất mạng hoặc chưa bắt được.
  static const _stale = Duration(seconds: 40);

  late final AppLifecycleListener _lifecycle;
  Timer? _timer;
  bool _asking = false;
  ChildLocation? _location;
  String? _problem;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onShow: _start, onHide: _stop);
    _location = widget.admin.findDevice(widget.deviceId)?.location;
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
    widget.admin.stopLocating(widget.deviceId);
  }

  Future<void> _ask() async {
    if (_asking) return;
    _asking = true;
    try {
      final location = await widget.admin.watchLocation(widget.deviceId);
      if (!mounted || _timer == null) return;
      setState(() {
        _problem = null;
        if (location != null) _location = location;
      });
    } on AdminException catch (error) {
      if (mounted) setState(() => _problem = error.message);
    } finally {
      _asking = false;
    }
  }

  Future<void> _openMap(ChildLocation location) async {
    final device = widget.admin.findDevice(widget.deviceId);
    final opened = await const GuardBridge().openMap(
      location.latitude,
      location.longitude,
      device?.label ?? 'Máy của bé',
    );
    if (!opened && mounted) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Máy này chưa có ứng dụng bản đồ để mở.')));
    }
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: widget.admin,
    builder: (context, _) {
      final device = widget.admin.findDevice(widget.deviceId);
      return Scaffold(
        appBar: AppBar(title: Text(device == null ? 'Vị trí của bé' : 'Vị trí · ${device.label}')),
        body: SafeArea(
          child: ListView(
            padding: const EdgeInsets.only(bottom: 40),
            children: [
              if (_problem case final problem?) ProblemNote(problem),
              if (_location case final location?)
                _Found(location: location, onOpenMap: () => _openMap(location))
              else
                _Waiting(device),
            ],
          ),
        ),
      );
    },
  );
}

/// Đã có vị trí: hiện toạ độ, sai số, giờ, và nút mở bản đồ.
class _Found extends StatelessWidget {
  const _Found({required this.location, required this.onOpenMap});

  final ChildLocation location;
  final VoidCallback onOpenMap;

  @override
  Widget build(BuildContext context) {
    final at = location.at;
    String two(int value) => '$value'.padLeft(2, '0');
    final time = '${at.hour}:${two(at.minute)}:${two(at.second)}';
    final stale = DateTime.now().difference(at) > _LocationPageState._stale;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.place_rounded, size: 56, color: Palette.forest),
              const SizedBox(height: 12),
              Text(
                'Vĩ độ ${location.latitude.toStringAsFixed(6)}\n'
                'Kinh độ ${location.longitude.toStringAsFixed(6)}',
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 8),
              Text(
                [
                  if (location.accuracy case final accuracy?) 'Sai số khoảng ${accuracy.round()} m',
                  'Lúc $time',
                ].join(' · '),
                style: const TextStyle(fontSize: 16, color: Palette.muted),
              ),
              if (stale)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Vị trí cũ: máy của bé đang mất mạng hoặc chưa bắt được tín hiệu.',
                    style: TextStyle(fontSize: 16, color: Palette.coral),
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
          child: FilledButton.icon(
            onPressed: onOpenMap,
            icon: const Icon(Icons.map_outlined),
            label: const Text('Mở trong bản đồ'),
          ),
        ),
      ],
    );
  }
}

/// Chưa có vị trí nào: giải thích máy của bé còn thiếu gì.
class _Waiting extends StatelessWidget {
  const _Waiting(this.device);

  final ChildDevice? device;

  @override
  Widget build(BuildContext context) {
    final (waiting, text) = switch (device?.report?.location) {
      false => (
        false,
        'Máy của bé chưa cấp quyền vị trí. Trên máy của bé, mở VinBS Kids, vào “Dành cho bố mẹ” > '
            '“Quyền của ứng dụng” > “Vị trí” rồi chọn “Cho phép mọi lúc”.',
      ),
      null => (
        false,
        'Máy của bé cần bản VinBS Kids mới nhất. iPhone chưa hỗ trợ xem vị trí từ xa.',
      ),
      true => (
        true,
        'Đang chờ máy của bé gửi vị trí. Máy của bé cần bật định vị và có mạng. Lần đầu có thể mất '
            'tới một phút, nhất là khi máy của bé đang tắt màn hình.',
      ),
    };
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 80, 24, 0),
      child: Column(
        children: [
          if (waiting) ...[const CircularProgressIndicator(), const SizedBox(height: 24)],
          Text(text, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18)),
        ],
      ),
    );
  }
}
