import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../exercises/exercise.dart';
import '../features/report_widgets.dart';
import '../theme.dart';
import 'admin_area.dart';
import 'admin_state.dart';
import 'child_account.dart';
import 'children_page.dart';
import 'location_page.dart';
import 'screen_page.dart';

/// Giám sát và cài đặt cho một bé. Cài đặt bài tập dùng chung; mỗi máy của bé có một khối riêng.
class ChildPage extends StatelessWidget {
  const ChildPage({super.key, required this.admin, required this.id});

  final AdminState admin;
  final int id;

  Future<void> _addDevice(BuildContext context) async {
    String? code;
    await runAdmin(context, () async => code = await admin.createLinkCode(id));
    if (code == null || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder: (_) => _CodeDialog(code: code!),
    );
    await admin.refresh();
  }

  Future<void> _rename(BuildContext context, ChildAccount child) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(title: 'Đổi tên bé', name: child.name),
    );
    if (name != null && context.mounted) {
      await runAdmin(context, () => admin.update(id, name: name));
    }
  }

  Future<void> _remove(BuildContext context, ChildAccount child) async {
    final agreed = await confirm(
      context,
      title: 'Xoá hồ sơ của ${child.name}?',
      body: 'Báo cáo bị xoá hẳn và mọi máy của bé thôi bị giám sát.',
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
          body: const Center(child: Text('Hồ sơ bé này không còn nữa.', style: titleStyle)),
        );
      }
      return Scaffold(
        appBar: AppBar(
          title: Text(child.name),
          actions: [
            PopupMenuButton<void Function()>(
              tooltip: 'Hồ sơ của bé',
              onSelected: (action) => action(),
              itemBuilder: (_) => [
                PopupMenuItem(value: () => _rename(context, child), child: const Text('Đổi tên')),
                PopupMenuItem(
                  value: () => _remove(context, child),
                  child: const Text('Xoá hồ sơ này'),
                ),
              ],
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.only(bottom: 40),
          children: [
            if (admin.problem case final problem?) ProblemNote(problem),
            const SizedBox(height: 6),
            GroupCard(
              children: [
                SwitchListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20),
                  title: const Text(
                    'Giám sát giờ chơi',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  ),
                  subtitle: Text(child.statusLine),
                  value: child.active,
                  onChanged: (value) => runAdmin(context, () => admin.update(id, active: value)),
                ),
              ],
            ),
            const SectionHeader('Giờ chơi và bài tập', note: 'Áp dụng cho mọi máy của bé'),
            GroupCard(children: _settings(context, child)),
            const SectionHeader('Thiết bị của bé'),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 4),
              child: FilledButton.icon(
                icon: const Icon(Icons.add_rounded),
                onPressed: () => _addDevice(context),
                label: const Text('Thêm máy'),
              ),
            ),
            if (child.devices.isEmpty)
              const _Note(
                'Chưa có máy nào. Bấm “Thêm máy” để lấy mã, rồi nhập mã trên máy của bé. Mỗi máy của '
                'bé thêm một lần; cùng bé dùng được nhiều máy.',
              ),
            for (final device in child.devices)
              _DeviceSection(admin: admin, child: child, device: device),
          ],
        ),
      );
    },
  );

  List<Widget> _settings(BuildContext context, ChildAccount child) => [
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
  ];
}

/// Một khối cho một máy của bé: trạng thái, các nút, báo cáo hôm nay, câu hỏi.
class _DeviceSection extends StatelessWidget {
  const _DeviceSection({required this.admin, required this.child, required this.device});

  final AdminState admin;
  final ChildAccount child;
  final ChildDevice device;

  static const _shownQuestions = 5;

  Future<void> _grant(BuildContext context) async {
    final sent = await runAdmin(context, () => admin.grantSession(device.id));
    if (!sent || !context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          device.isIPhone
              ? 'Đã gửi. iPhone của bé nhận khi bé mở VinBS Kids.'
              : 'Đã gửi. ${device.label} nhận trong khoảng 30 giây và được chơi '
                    '${child.sessionMinutes} phút.',
        ),
      ),
    );
  }

  Future<void> _rename(BuildContext context) async {
    final name = await showDialog<String>(
      context: context,
      builder: (_) => _RenameDialog(title: 'Đổi tên máy', name: device.name ?? ''),
    );
    if (name != null && context.mounted) {
      await runAdmin(context, () => admin.renameDevice(device.id, name));
    }
  }

  Future<void> _remove(BuildContext context) async {
    final agreed = await confirm(
      context,
      title: 'Gỡ ${device.label}?',
      body:
          'Máy này thôi bị giám sát và báo cáo của nó bị xoá. Các máy khác của bé vẫn giữ nguyên.',
      action: 'Gỡ máy',
    );
    if (!agreed || !context.mounted) return;
    await runAdmin(context, () => admin.removeDevice(device.id));
  }

  void _open(BuildContext context, Widget page) =>
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));

  @override
  Widget build(BuildContext context) {
    final today = device.today;
    final questions = today?.questions ?? const <AskedQuestion>[];
    return Card(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 6),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ListTile(
              leading: IconTile(
                device.isIPhone ? Icons.phone_iphone_rounded : Icons.phone_android_rounded,
                active: device.online,
              ),
              title: Text(
                device.label,
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              subtitle: Text(device.statusLine(child.active)),
              trailing: PopupMenuButton<void Function()>(
                tooltip: 'Máy này',
                onSelected: (action) => action(),
                itemBuilder: (_) => [
                  PopupMenuItem(value: () => _rename(context), child: const Text('Đổi tên máy')),
                  PopupMenuItem(value: () => _remove(context), child: const Text('Gỡ máy')),
                ],
              ),
            ),
            if (device.watching(child.active))
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.videogame_asset_outlined),
                  onPressed: () => _grant(context),
                  label: Text('Cho chơi ngay ${child.sessionMinutes} phút'),
                ),
              ),
            if (!device.isIPhone)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 4),
                child: Row(
                  children: [
                    _tile(
                      icon: Icons.visibility_outlined,
                      label: 'Xem màn hình',
                      onTap: () => _open(context, ScreenPage(admin: admin, deviceId: device.id)),
                    ),
                    const SizedBox(width: 10),
                    _tile(
                      icon: Icons.place_outlined,
                      label: 'Xem đang ở đâu',
                      onTap: () => _open(context, LocationPage(admin: admin, deviceId: device.id)),
                    ),
                  ],
                ),
              ),
            _webFilter(),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: Text('Hôm nay', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
            ),
            if (today == null)
              const _Note('Hôm nay máy này chưa gửi báo cáo.')
            else
              TodaySummary(
                played: today.played,
                apps: today.apps,
                locks: today.locks,
                results: today.results,
              ),
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 16, 20, 4),
              child: Text(
                'Câu hỏi hôm nay',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
              ),
            ),
            if (questions.isEmpty)
              const _Note('Chưa có câu nào. Khi bé hết giờ và làm bài, từng câu hỏi hiện ở đây.'),
            for (final question in questions.take(_shownQuestions)) QuestionTile(question),
            if (questions.length > _shownQuestions)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: () => _open(
                    context,
                    QuestionsPage(admin: admin, deviceId: device.id, title: device.label),
                  ),
                  child: Text(
                    'Xem cả ${questions.length} câu',
                    style: const TextStyle(fontSize: 17),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Nút vuông nửa hàng: biểu tượng trên, chữ dưới.
  Widget _tile({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) => Expanded(
    child: OutlinedButton(
      onPressed: onTap,
      style: const ButtonStyle(
        padding: WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 8, vertical: 14)),
        textStyle: WidgetStatePropertyAll(
          TextStyle(fontFamily: uiFont, fontSize: 15, fontWeight: FontWeight.w600),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 26),
          const SizedBox(height: 6),
          Text(label, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
        ],
      ),
    ),
  );

  Widget _webFilter() {
    final on = device.report?.webFilter;
    final text = switch ((on, device.isIPhone)) {
      (true, true) => 'Đang bật bộ lọc web người lớn của Apple',
      (_, true) => 'Tự bật khi bố mẹ kích hoạt giám sát',
      (true, false) => 'Chặn web người lớn: đang bật',
      (false, false) => 'Chặn web người lớn: chưa bật. Bật trong “Dành cho bố mẹ” > “Quyền của ứng dụng” trên máy này',
      (null, false) => 'Chặn web người lớn: máy cần Android 9 trở lên và bản mới nhất',
    };
    return ListTile(
      dense: true,
      leading: Icon(
        on == true ? Icons.verified_user_outlined : Icons.gpp_maybe_outlined,
        color: on == true ? Palette.leaf : Palette.coral,
        size: 26,
      ),
      title: Text(text, style: const TextStyle(fontSize: 15)),
    );
  }
}

/// Mọi câu hỏi gần đây trong ngày của một máy, mới nhất đứng đầu.
class QuestionsPage extends StatelessWidget {
  const QuestionsPage({
    super.key,
    required this.admin,
    required this.deviceId,
    required this.title,
  });

  final AdminState admin;
  final int deviceId;
  final String title;

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text('Câu hỏi hôm nay · $title')),
    body: ListenableBuilder(
      listenable: admin,
      builder: (context, _) => ListView(
        padding: const EdgeInsets.only(bottom: 40),
        children: [
          for (final question
              in admin.findDevice(deviceId)?.today?.questions ?? const <AskedQuestion>[])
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
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
    child: Text(text, style: const TextStyle(fontSize: 16, color: Palette.muted)),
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
    trailing: Container(
      padding: const EdgeInsets.only(left: 14, right: 6),
      decoration: BoxDecoration(color: Palette.mint, borderRadius: BorderRadius.circular(12)),
      child: DropdownButton<T>(
        value: value,
        underline: const SizedBox.shrink(),
        borderRadius: BorderRadius.circular(16),
        dropdownColor: Colors.white,
        icon: const Icon(Icons.expand_more_rounded, color: Palette.forest),
        style: const TextStyle(
          fontFamily: uiFont,
          fontSize: 16,
          fontWeight: FontWeight.w700,
          color: Palette.forest,
        ),
        items: [
          for (final option in options) DropdownMenuItem(value: option, child: Text(label(option))),
        ],
        onChanged: (picked) => onChanged(picked as T),
      ),
    ),
  );
}

class _Kinds extends StatelessWidget {
  const _Kinds({required this.kinds, required this.onChanged});

  final Set<ExerciseKind> kinds;
  final ValueChanged<Set<ExerciseKind>> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Dạng bài', style: titleStyle),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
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
          'Trên máy của bé, mở VinBS Kids, chọn “Đây là máy của bé” rồi nhập mã này. Mã dùng được '
          'một lần, trong 15 phút. Mỗi máy cần một mã mới.',
          style: TextStyle(fontSize: 17),
        ),
      ],
    ),
    actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Xong'))],
  );
}

class _RenameDialog extends StatefulWidget {
  const _RenameDialog({required this.title, required this.name});

  final String title;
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
    title: Text(widget.title),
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
