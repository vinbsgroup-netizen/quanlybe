import 'package:flutter/material.dart';

import '../core/guard_bridge.dart';
import '../exercises/exercise.dart';
import '../theme.dart';

// Dùng chung cho khu vực bố mẹ trên máy của bé và tài khoản quản trị.

const titleStyle = TextStyle(fontSize: 18);

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 28, 20, 8),
    child: Text(
      text,
      style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Palette.forest),
    ),
  );
}

/// Số liệu trong ngày: giờ chơi, số lần hết giờ, kết quả làm bài.
class TodaySummary extends StatelessWidget {
  const TodaySummary({
    super.key,
    required this.played,
    required this.apps,
    required this.locks,
    required this.results,
  });

  /// Null nếu máy của bé không đo được, như trên iOS.
  final Duration? played;
  final List<({String label, Duration time})> apps;
  final int locks;
  final Map<ExerciseKind, ExerciseTally> results;

  static String _format(Duration time) {
    if (time.inMinutes < 1) return 'dưới 1 phút';
    final hours = time.inHours;
    final minutes = time.inMinutes % 60;
    return [if (hours > 0) '$hours giờ', if (minutes > 0) '$minutes phút'].join(' ');
  }

  @override
  Widget build(BuildContext context) {
    final answered = results.entries.where((e) => e.value.right + e.value.wrong > 0);
    final rows = <({String name, String value, bool nested})>[
      if (played case final played?) ...[
        (
          name: 'Tổng giờ chơi',
          value: played == Duration.zero ? 'chưa chơi' : _format(played),
          nested: false,
        ),
        for (final app in apps.take(5)) (name: app.label, value: _format(app.time), nested: true),
      ],
      (name: 'Số lần hết giờ', value: '$locks', nested: false),
      if (answered.isEmpty)
        (name: 'Bài tập', value: 'chưa làm bài nào', nested: false)
      else
        for (final MapEntry(:key, :value) in answered)
          (name: key.label, value: 'đúng ${value.right}, sai ${value.wrong}', nested: false),
    ];
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          for (final row in rows)
            Padding(
              padding: EdgeInsets.fromLTRB(row.nested ? 16 : 0, 5, 0, 5),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      row.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 17, color: row.nested ? Palette.muted : null),
                    ),
                  ),
                  Text(
                    row.value,
                    style: TextStyle(
                      fontSize: 17,
                      fontWeight: row.nested ? FontWeight.w400 : FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

/// Hỏi lại trước khi làm việc khó đảo ngược.
Future<bool> confirm(
  BuildContext context, {
  required String title,
  required String body,
  required String action,
}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body, style: const TextStyle(fontSize: 17)),
        actions: [
          TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Để sau')),
          TextButton(
            style: TextButton.styleFrom(foregroundColor: Palette.coral),
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;
