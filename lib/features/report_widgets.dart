import 'package:flutter/material.dart';

import '../core/guard_bridge.dart';
import '../exercises/exercise.dart';
import '../theme.dart';

// Dùng chung cho khu vực bố mẹ trên máy của bé và tài khoản quản trị.

const titleStyle = TextStyle(fontSize: 17, fontWeight: FontWeight.w600);

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.text, {super.key, this.note});

  final String text;

  /// Dòng nhỏ dưới tiêu đề, nói rõ phạm vi của nhóm.
  final String? note;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 28, 20, 10),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          text,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
            color: Palette.ink,
          ),
        ),
        if (note case final note?)
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Text(note, style: const TextStyle(fontSize: 14, color: Palette.muted)),
          ),
      ],
    ),
  );
}

/// Nhóm các dòng liên quan trong một thẻ trắng bo góc.
class GroupCard extends StatelessWidget {
  const GroupCard({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children),
    ),
  );
}

/// Màn trống: biểu tượng lớn, một câu tiêu đề và lời chỉ cách bắt đầu.
class EmptyState extends StatelessWidget {
  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.action,
  });

  final IconData icon;
  final String title;
  final String message;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(32, 64, 32, 0),
    child: Column(
      children: [
        Container(
          width: 96,
          height: 96,
          decoration: const BoxDecoration(color: Palette.mint, shape: BoxShape.circle),
          child: Icon(icon, size: 46, color: Palette.forest),
        ),
        const SizedBox(height: 22),
        Text(
          title,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700, color: Palette.ink),
        ),
        const SizedBox(height: 8),
        Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 16, height: 1.5, color: Palette.muted),
        ),
        if (action case final action?) ...[const SizedBox(height: 22), action],
      ],
    ),
  );
}

/// Biểu tượng trong ô vuông bo góc nền nhạt, đứng đầu một dòng.
class IconTile extends StatelessWidget {
  const IconTile(this.icon, {super.key, this.active = true, this.color});

  final IconData icon;

  /// Tắt thì xám đi, như máy đang mất mạng.
  final bool active;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final tint = color ?? (active ? Palette.forest : Palette.muted);
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: color != null
            ? tint.withValues(alpha: 0.1)
            : (active ? Palette.mint : const Color(0xFFECF0EE)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Icon(icon, size: 24, color: tint),
    );
  }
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
    final played = this.played;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              if (played != null) ...[
                Expanded(
                  child: _Stat(
                    icon: Icons.sports_esports_outlined,
                    label: 'Tổng giờ chơi',
                    value: played == Duration.zero ? 'chưa chơi' : _format(played),
                  ),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: _Stat(
                  icon: Icons.lock_clock_outlined,
                  label: 'Số lần hết giờ',
                  value: '$locks',
                ),
              ),
            ],
          ),
          if (played != null && apps.isNotEmpty) ...[
            const SizedBox(height: 8),
            for (final app in apps.take(5))
              _Line(name: app.label, value: _format(app.time), muted: true),
          ],
          const SizedBox(height: 6),
          if (answered.isEmpty)
            const _Line(name: 'Bài tập', value: 'chưa làm bài nào')
          else
            for (final MapEntry(:key, :value) in answered)
              _Line(name: key.label, value: 'đúng ${value.right}, sai ${value.wrong}'),
        ],
      ),
    );
  }
}

/// Một ô số liệu nổi bật.
class _Stat extends StatelessWidget {
  const _Stat({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
    decoration: BoxDecoration(color: Palette.mint, borderRadius: BorderRadius.circular(16)),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, size: 22, color: Palette.forest),
        const SizedBox(height: 8),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700, color: Palette.ink),
          ),
        ),
        Text(label, style: const TextStyle(fontSize: 13.5, color: Palette.muted)),
      ],
    ),
  );
}

/// Một dòng tên và giá trị.
class _Line extends StatelessWidget {
  const _Line({required this.name, required this.value, this.muted = false});

  final String name;
  final String value;

  /// Dòng con, như số phút của từng ứng dụng.
  final bool muted;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.fromLTRB(muted ? 6 : 4, 6, 4, 6),
    child: Row(
      children: [
        if (muted) ...[
          const Icon(Icons.circle, size: 6, color: Palette.leaf),
          const SizedBox(width: 10),
        ],
        Expanded(
          child: Text(
            name,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 15.5, color: muted ? Palette.muted : Palette.ink),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 15.5,
            fontWeight: muted ? FontWeight.w500 : FontWeight.w700,
            color: muted ? Palette.muted : Palette.ink,
          ),
        ),
      ],
    ),
  );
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
