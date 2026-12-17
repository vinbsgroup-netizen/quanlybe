import 'dart:async';

import 'package:flutter/material.dart';

import '../core/voice.dart';
import '../exercises/exercise.dart';
import '../exercises/generator.dart';
import '../theme.dart';
import 'exercise_view.dart';

/// Cho bố mẹ làm thử bài của từng lớp. Không tính giờ, không ghi vào báo cáo, không cần liên kết.
class TryPage extends StatefulWidget {
  const TryPage({super.key});

  @override
  State<TryPage> createState() => _TryPageState();
}

class _TryPageState extends State<TryPage> {
  final _voice = Voice();
  var _generator = ExerciseGenerator(Level.grade1);

  /// Mở đầu bằng phép tính, vì dạng này không cần hỏi quyền micro.
  ExerciseKind _kind = ExerciseKind.math;
  late Exercise _exercise = _generator.next(_kind, speech: false);

  /// Null là chưa thử bật micro.
  bool? _hearing;
  int _serial = 0;
  ExerciseOutcome? _outcome;
  Timer? _advance;

  @override
  void initState() {
    super.initState();
    _voice.prepareSpeaking();
  }

  @override
  void dispose() {
    _advance?.cancel();
    _voice.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    _advance?.cancel();
    final serial = ++_serial;
    if (_hearing != null) await _voice.stopListening();
    if (_kind != ExerciseKind.math) _hearing ??= await _voice.prepareHearing();
    // Trong lúc chờ hỏi quyền micro, người dùng có thể đã chọn bài khác hoặc thoát ra.
    if (!mounted || serial != _serial) return;
    setState(() {
      _outcome = null;
      _exercise = _generator.next(_kind, speech: _hearing ?? false);
    });
  }

  void _chooseLevel(Level level) {
    setState(() => _generator = ExerciseGenerator(level));
    _next();
  }

  void _chooseKind(ExerciseKind kind) {
    setState(() => _kind = kind);
    _next();
  }

  void _onOutcome(ExerciseOutcome outcome, [String? given]) {
    if (_outcome != null) return;
    if (outcome == ExerciseOutcome.cannotHear) {
      _hearing = false;
      _next();
      return;
    }
    final correct = outcome == ExerciseOutcome.correct;
    setState(() => _outcome = outcome);
    if (!correct) _voice.say(_exercise.solution);
    _advance = Timer(Duration(milliseconds: correct ? 1300 : 4000), _next);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Làm thử câu hỏi'),
      actions: [TextButton(onPressed: _next, child: const Text('Câu khác'))],
    ),
    body: Column(
      children: [
        _Chips<Level>(
          options: Level.values,
          value: _generator.level,
          label: (level) => level.label,
          onChanged: _chooseLevel,
        ),
        _Chips<ExerciseKind>(
          options: ExerciseKind.values,
          value: _kind,
          label: (kind) => kind.label,
          onChanged: _chooseKind,
        ),
        Expanded(
          child: ExerciseView(
            key: ObjectKey(_exercise),
            exercise: _exercise,
            voice: _voice,
            outcome: _outcome,
            onOutcome: _onOutcome,
          ),
        ),
      ],
    ),
  );
}

class _Chips<T> extends StatelessWidget {
  const _Chips({
    required this.options,
    required this.value,
    required this.label,
    required this.onChanged,
  });

  final List<T> options;
  final T value;
  final String Function(T) label;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) => SingleChildScrollView(
    scrollDirection: Axis.horizontal,
    padding: const EdgeInsets.symmetric(horizontal: 16),
    child: Row(
      spacing: 8,
      children: [
        for (final option in options)
          ChoiceChip(
            label: Text(label(option), style: const TextStyle(fontSize: 16)),
            selected: option == value,
            selectedColor: Palette.sun,
            showCheckmark: false,
            onSelected: (_) => onChanged(option),
          ),
      ],
    ),
  );
}
