import 'dart:math';

import 'package:flutter/material.dart';

import '../core/app_state.dart';
import '../core/guard_bridge.dart';
import '../theme.dart';
import 'parent_page.dart';

/// Màn hình của bé khi vẫn còn giờ chơi.
class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final status = state.status;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Expanded(
                child: Center(
                  child: SingleChildScrollView(
                    child: switch (status) {
                      GuardStatus(active: false) => const _Inactive(
                        title: 'Chờ bố mẹ kích hoạt',
                        body:
                            'Máy này đã liên kết. Bố mẹ mở ứng dụng trên máy của mình và bật '
                            '“Giám sát giờ chơi” thì máy bắt đầu tính giờ.',
                      ),
                      GuardStatus(ready: false) => const _Inactive(
                        title: 'Chưa giám sát được',
                        body: 'Máy chưa cấp đủ quyền. Bố mẹ vào khu vực bên dưới để cấp.',
                      ),
                      _ => _PlayTime(state: state),
                    },
                  ),
                ),
              ),
              if (state.update != null)
                const Text(
                  'Có bản mới. Bố mẹ vào khu vực bên dưới để cập nhật.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 16, color: Palette.muted),
                ),
              TextButton.icon(
                onPressed: () => openParentArea(context),
                icon: const Icon(Icons.lock_outline_rounded),
                label: const Text('Dành cho bố mẹ', style: TextStyle(fontSize: 16)),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PlayTime extends StatelessWidget {
  const _PlayTime({required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    final GuardStatus(:remaining, :sessionMinutes) = state.status;
    final minutes = remaining == null ? sessionMinutes : (remaining.inSeconds / 60).ceil();
    final fraction = remaining == null
        ? 1.0
        : remaining.inSeconds / Duration(minutes: sessionMinutes).inSeconds;
    return Column(
      children: [
        Semantics(
          label: 'Còn $minutes phút chơi',
          excludeSemantics: true,
          child: SizedBox.square(
            dimension: 260,
            child: CustomPaint(
              painter: _DialPainter(fraction: fraction, steps: sessionMinutes),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    '$minutes',
                    style: const TextStyle(fontSize: 88, fontWeight: FontWeight.w700, height: 1),
                  ),
                  const Text('phút chơi', style: TextStyle(fontSize: 20, color: Palette.muted)),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 32),
        Text(
          remaining == null ? 'Mỗi lượt bé được chơi $minutes phút' : 'Bé còn $minutes phút chơi',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 8),
        Text(
          'Hết giờ thì làm đúng ${state.requiredCount} bài để chơi tiếp nhé.',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18, color: Palette.muted),
        ),
      ],
    );
  }
}

class _Inactive extends StatelessWidget {
  const _Inactive({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) => Column(
    children: [
      const Icon(Icons.timer_off_outlined, size: 72, color: Palette.muted),
      const SizedBox(height: 20),
      Text(
        title,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
      ),
      const SizedBox(height: 8),
      Text(
        body,
        textAlign: TextAlign.center,
        style: const TextStyle(fontSize: 18, color: Palette.muted),
      ),
    ],
  );
}

/// Mặt đồng hồ chia vạch theo phút; vạch tắt dần khi giờ chơi vơi đi.
class _DialPainter extends CustomPainter {
  _DialPainter({required this.fraction, required this.steps});

  final double fraction;
  final int steps;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.shortestSide / 2;
    final lit = (fraction * steps).ceil();
    final paint = Paint()
      ..strokeWidth = min(14, radius * 4 / steps)
      ..strokeCap = StrokeCap.round;
    for (var i = 0; i < steps; i++) {
      final angle = 2 * pi * i / steps - pi / 2;
      final direction = Offset(cos(angle), sin(angle));
      paint.color = i < lit ? Palette.leaf : Palette.leaf.withValues(alpha: 0.16);
      canvas.drawLine(center + direction * (radius - 30), center + direction * (radius - 8), paint);
    }
  }

  @override
  bool shouldRepaint(_DialPainter old) => old.fraction != fraction || old.steps != steps;
}
