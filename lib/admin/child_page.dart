import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../exercises/exercise.dart';
import '../features/report_widgets.dart';
import '../theme.dart';
import 'admin_area.dart';
import 'admin_state.dart';
import 'child_account.dart';
import 'children_page.dart';

/// Giám sát và cài đặt cho một tài khoản con.
class ChildPage extends StatelessWidget {
  const ChildPage({super.key, required this.admin, required this.id});

  final AdminState admin;
  final int id;

  static const _shownQuestions = 5;

  Future<void> _showCode(BuildContext context, ChildAccount child) async {
    if (child.linked) {
      final agreed = await confirm(
        context,
        title: 'Chuyển sang máy khác?',
        body: 'Khi máy mới nhập mã, máy đang liên kết thôi bị giám sát.',
        action: 'Lấy mã',
      );
      if (!agreed || !context.mounted) return;
    }
    String? code;
    await runAdmin(context, () async => code = await admin.createLinkCode(id));
    if (code == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _CodeDialog(code: code!),
    );
    await admin.refresh();
  }

  Future<void> _grant(BuildContext context, ChildAccount child) async {
    final sent = await runAdmin(context, () => admin.grantSession(id));
    if (!sent || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          child.isIPhone
              ? 'Đã gửi. iPhone của bé nhận khi bé mở Quản Lý Bé.'
              : 'Đã gửi. Máy của bé nhận trong khoảng 30 giây và được chơi '
                    '${child.sessionMinutes} phút.',
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context, ChildAccount child) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(name: child.name),
    );
    if (name != null && context.mounted) {
      await runAdmin(context, () => admin.update(id, name: name));
    }
  }

  Future<void> _remove(BuildContext context, ChildAccount child) async {
    final agreed = await confirm(
      context,
      title: 'Xoá tài khoản của ${child.name}?',
      body: 'Báo cáo bị xoá hẳn và máy của bé thôi bị giám sát.',
      action: 'Xoá hẳn',
    );
    if (!agreed || !context.mounted) return;
    final removed = await runAdmin(context, () => admin.removeChild(id));
    if (removed && context.mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: admin,
    builder: (context, _) {
      final child = admin.find(id);
      if (child == null) {
        return Scaffold(
          appBar: AppBar(),
          body: const Center(child: Text('Tài khoản con này không còn nữa.', style: titleStyle)),
        );
      }
      return Scaffold(
        appBar: AppBar(
          title: Text(child.name),
          actions: [
            PopupMenuButton<void Function()>(
              tooltip: 'Tài khoản của bé',
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(value: () => _rename(context, child), child: const Text('Đổi tên')),
                if (child.linked)
                  PopupMenuItem(
                    value: () => _showCode(context, child),
                    child: const Text('Chuyển sang máy khác'),
                  ),
                PopupMenuItem(
                  value: () => _remove(context, child),
                  child: const Text('Xoá tài khoản này'),
                ),
              ],
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            if (admin.problem case final problem?) ProblemNote(problem),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              title: const Text('Giám sát giờ chơi', style: titleStyle),
              subtitle: Text(child.statusLine),
              value: child.active,
              onChanged: (value) => runAdmin(context, () => admin.update(id, active: value)),
            ),
            if (!child.linked)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: FilledButton(
                  onPressed: () => _showCode(context, child),
                  child: const Text('Lấy mã liên kết'),
                ),
              ),
            if (child.watching)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: OutlinedButton(
                  onPressed: () => _grant(context, child),
                  child: Text('Cho chơi ${child.sessionMinutes} phút, không cần làm bài'),
                ),
              ),
            ..._questions(context, child),
            ..._today(child),
            ..._settings(context, child),
          ],
        ),
      );
    },
  );

  List<Widget> _questions(BuildContext context, ChildAccount child) {
    final questions = child.today?.questions ?? const <AskedQuestion>[];
    return [
      const SectionHeader('Câu hỏi của bé hôm nay'),
      if (questions.isEmpty)
        const _Note('Chưa có câu nào. Khi bé hết giờ và làm bài, từng câu hỏi sẽ hiện ở đây.'),
      for (final question in questions.take(_shownQuestions)) QuestionTile(question),
      if (questions.length > _shownQuestions)
        Align(
          alignment: Alignment.centerLeft,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: TextButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => QuestionsPage(admin: admin, id: id),
                ),
              ),
              child: Text('Xem cả ${questions.length} câu', style: const TextStyle(fontSize: 17)),
            ),
          ),
        ),
    ];
  }

  List<Widget> _today(ChildAccount child) {
    final today = child.today;
    return [
      const SectionHeader('Hôm nay'),
      if (today == null)
        const _Note('Hôm nay máy của bé chưa gửi báo cáo.')
      else
        TodaySummary(
          played: today.played,
          apps: today.apps,
          locks: today.locks,
          results: today.results,
        ),
    ];
  }

  List<Widget> _settings(BuildContext context, ChildAccount child) => [
    const SectionHeader('Giờ chơi và bài tập'),
    _Choice<int>(
      title: 'Mỗi lượt chơi',
      value: child.sessionMinutes,
      // Mức 1 phút chỉ để demo; máy chủ cũng chỉ nhận khi chạy ở môi trường local.
      options: const [if (kDebugMode) 1, 15, 20, 30, 45, 60],
      label: (minutes) => '$minutes phút',
      onChanged: (value) => runAdmin(context, () => admin.update(id, sessionMinutes: value)),
    ),
    _Choice<int>(
      title: 'Số bài phải làm đúng',
      value: child.requiredCount,
      options: const [3, 4, 5, 6, 8, 10],
      label: (count) => '$count bài',
      onChanged: (value) => runAdmin(context, () => admin.update(id, requiredCount: value)),
    ),
    _Choice<Level>(
      title: 'Trình độ',
      value: child.level,
      options: Level.values,
      label: (level) => level.label,
      onChanged: (value) => runAdmin(context, () => admin.update(id, level: value)),
    ),
    _Kinds(
      kinds: child.kinds,
      onChanged: (value) => runAdmin(context, () => admin.update(id, kinds: value)),
    ),
    const SizedBox(height: 24),
    const _Note(
      'Ứng dụng nào bị tính giờ, mã PIN và quyền của máy: chỉnh trên máy của bé, trong “Dành cho '
      'bố mẹ”.',
    ),
  ];
}

/// Mọi câu hỏi gần đây trong ngày, mới nhất đứng đầu.
class QuestionsPage extends StatelessWidget {
  const QuestionsPage({super.key, required this.admin, required this.id});

  final AdminState admin;
  final int id;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Câu hỏi của bé hôm nay')),
    body: ListenableBuilder(
      listenable: admin,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          for (final question in admin.find(id)?.today?.questions ?? const <AskedQuestion>[])
            QuestionTile(question),
        ],
      ),
    ),
  );
}

class QuestionTile extends StatelessWidget {
  const QuestionTile(this.question, {super.key});

  final AskedQuestion question;

  @override
  Widget build(BuildContext context) {
    final AskedQuestion(:at, :correct, :given) = question;
    final (icon, color, meaning) = switch (correct) {
      true => (Icons.check_circle_rounded, Palette.leaf, 'Đúng'),
      false => (Icons.cancel_rounded, Palette.coral, 'Sai'),
      null => (Icons.pending_outlined, Palette.muted, 'Chưa trả lời'),
    };
    return ListTile(
      leading: Icon(icon, color: color, size: 30, semanticLabel: meaning),
      title: Text(
        '${question.kind.label}: ${question.text}',
        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
      ),
      subtitle: Text(
        [
          'Đáp án: ${question.solution}',
          if (correct == null) 'Bé chưa trả lời' else if (given != null) 'Bé trả lời: $given',
        ].join('\n'),
        style: const TextStyle(fontSize: 16),
      ),
      trailing: Text(
        '${at.hour}:${'${at.minute}'.padLeft(2, '0')}',
        style: const TextStyle(fontSize: 15, color: Palette.muted),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(horizontal: 20),
    child: Text(text, style: const TextStyle(fontSize: 17, color: Palette.muted)),
  );
}

class _Choice<T> extends StatelessWidget {
  const _Choice({
    required this.title,
    required this.value,
    required this.options,
    required this.label,
    required this.onChanged,
  });

  final String title;
  final T value;
  final List<T> options;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => ListTile(
    title: Text(title, style: titleStyle),
    trailing: DropdownButton<T>(
      value: value,
      underline: const SizedBox.shrink(),
      style: const TextStyle(
        fontFamily: readingFont,
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: Palette.ink,
      ),
      items: [
        for (final option in options) DropdownMenuItem(value: option, child: Text(label(option))),
      ],
      onChanged: (picked) => onChanged(picked as T),
    ),
  );
}

class _Kinds extends StatelessWidget {
  const _Kinds({required this.kinds, required this.onChanged});

  final Set<ExerciseKind> kinds;
  final ValueChanged<Set<ExerciseKind>> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Dạng bài', style: titleStyle),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final kind in ExerciseKind.values)
              FilterChip(
                label: Text(kind.label, style: const TextStyle(fontSize: 16)),
                selected: kinds.contains(kind),
                // Luôn giữ lại ít nhất một dạng, nếu không bé sẽ không có bài nào để làm.
                onSelected: kinds.length == 1 && kinds.contains(kind)
                    ? null
                    : (on) => onChanged(on ? {...kinds, kind} : kinds.difference({kind})),
              ),
          ],
        ),
      ],
    ),
  );
}

class _CodeDialog extends StatelessWidget {
  const _CodeDialog({required this.code});

  final String code;

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Mã liên kết'),
    scrollable: true,
    content: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        FittedBox(
          child: Text(
            code,
            style: const TextStyle(fontSize: 36, fontWeight: FontWeight.w700, letterSpacing: 4),
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Trên máy của bé, mở Quản Lý Bé, chọn “Đây là máy của bé” rồi nhập mã này. Mã dùng được '
          'một lần, trong 15 phút.',
          style: TextStyle(fontSize: 17),
        ),
      ],
    ),
    actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Xong'))],
  );
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.name});

  final String name;

  @override
  State<_RenameDialog> createState() => _RenameDialogState();
}

class _RenameDialogState extends State<_RenameDialog> {
  late final _name = TextEditingController(text: widget.name);

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _save() {
    final name = _name.text.trim();
    if (name.isNotEmpty) Navigator.of(context).pop(name);
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: const Text('Đổi tên'),
    content: TextField(
      controller: _name,
      autofocus: true,
      maxLength: 50,
      textCapitalization: TextCapitalization.words,
      decoration: const InputDecoration(border: OutlineInputBorder(), counterText: ''),
      onSubmitted: (_) => _save(),
    ),
    actions: [
      TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Để sau')),
      TextButton(onPressed: _save, child: const Text('Lưu')),
    ],
  );
}
