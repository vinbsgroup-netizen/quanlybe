import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../core/app_state.dart';
import '../core/guard_bridge.dart';
import '../core/voice.dart';
import '../exercises/exercise.dart';
import '../exercises/generator.dart';
import '../theme.dart';
import 'exercise_view.dart';
import 'parent_page.dart';

/// Màn khoá: bé phải làm đúng đủ số bài thì mới được chơi tiếp.
class LockPage extends StatefulWidget {
  const LockPage({super.key});

  @override
  State<LockPage> createState() => _LockPageState();
}

class _LockPageState extends State<LockPage> {
  final _voice = Voice();
  late final AppState _app = AppScope.read(context);
  late final _generator = ExerciseGenerator(_app.level);
  late final List<ExerciseKind> _plan = _generator.plan(_app.requiredCount, _app.kinds);

  int _passed = 0;
  int _serial = 0;
  bool _started = false;
  bool _hearing = false;
  Exercise? _exercise;
  ExerciseOutcome? _outcome;
  Timer? _advance;

  bool get _finished => _passed >= _plan.length;

  @override
  void initState() {
    super.initState();
    _voice.prepareSpeaking();
  }

  @override
  void dispose() {
    _advance?.cancel();
    _voice.dispose();
    _app.celebrating = null;
    super.dispose();
  }

  Future<void> _start() async {
    setState(() => _started = true);
    final needsHearing = _app.kinds.any((kind) => kind != ExerciseKind.math);
    _hearing = needsHearing && await _voice.prepareHearing();
    if (mounted) _next();
  }

  void _next() {
    setState(() {
      _outcome = null;
      _serial++;
      _exercise = _generator.next(_plan[_passed], speech: _hearing);
    });
    _app.bridge.recordQuestion(_exercise!);
  }

  Future<void> _onOutcome(ExerciseOutcome outcome, [String? given]) async {
    if (_outcome != null) return;
    final exercise = _exercise!;
    if (outcome == ExerciseOutcome.cannotHear) {
      _hearing = false;
      _next();
      return;
    }
    final correct = outcome == ExerciseOutcome.correct;
    _app.bridge.recordResult(exercise.kind, correct: correct, given: given);
    setState(() => _outcome = outcome);
    if (!correct) _voice.say(exercise.solution);
    _advance = Timer(Duration(milliseconds: correct ? 1300 : 4000), () async {
      if (correct) _passed++;
      if (!_finished) {
        _next();
        return;
      }
      _app.celebrating = widget.key;
      await _app.bridge.grantSession();
      if (!mounted) return;
      setState(() {});
      _voice.say('Giỏi quá! Bé được chơi tiếp.');
    });
  }

  Future<void> _playOn() async {
    _app.celebrating = null;
    await _app.bridge.leave();
    await _app.refresh();
  }

  @override
  Widget build(BuildContext context) {
    final exercise = _exercise;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !onIOS) _app.bridge.goHome();
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: lightBarIcons,
        child: Scaffold(
          backgroundColor: Palette.forest,
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
                  child: Row(
                    children: [
                      Expanded(
                        child: _Stars(passed: _passed, total: _plan.length),
                      ),
                      if (!_finished)
                        IconButton(
                          onPressed: () => openParentArea(context),
                          tooltip: 'Dành cho bố mẹ',
                          color: Colors.white70,
                          icon: const Icon(Icons.lock_outline_rounded),
                        ),
                    ],
                  ),
                ),
                Expanded(
                  child: switch (exercise) {
                    _ when _finished => _Finished(
                      minutes: _app.status.sessionMinutes,
                      onPlay: onIOS ? null : _playOn,
                    ),
                    null => _Intro(
                      count: _plan.length,
                      minutes: _app.status.sessionMinutes,
                      onStart: _started ? null : _start,
                    ),
                    _ => Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: Palette.paper,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
                      ),
                      child: ExerciseView(
                        key: ValueKey(_serial),
                        exercise: exercise,
                        voice: _voice,
                        outcome: _outcome,
                        onOutcome: _onOutcome,
                      ),
                    ),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Stars extends StatelessWidget {
  const _Stars({required this.passed, required this.total});

  final int passed;
  final int total;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Đã đúng $passed trên $total bài',
    child: Wrap(
      children: [
        for (var i = 0; i < total; i++)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            transitionBuilder: (child, animation) => ScaleTransition(
              scale: CurvedAnimation(parent: animation, curve: Curves.easeOutBack),
              child: child,
            ),
            child: Icon(
              i < passed ? Icons.star_rounded : Icons.star_outline_rounded,
              key: ValueKey(i < passed),
              size: 38,
              color: i < passed ? Palette.sun : Colors.white38,
            ),
          ),
      ],
    ),
  );
}

class _Intro extends StatelessWidget {
  const _Intro({required this.count, required this.minutes, required this.onStart});

  final int count;
  final int minutes;
  final VoidCallback? onStart;

  @override
  Widget build(BuildContext context) => _Message(
    title: 'Hết giờ chơi rồi!',
    body: 'Làm đúng $count bài là bé được chơi tiếp $minutes phút.',
    action: FilledButton(
      style: sunButton,
      onPressed: onStart,
      child: Text(onStart == null ? 'Đang chuẩn bị bài…' : 'Bắt đầu làm bài'),
    ),
  );
}

class _Finished extends StatelessWidget {
  const _Finished({required this.minutes, required this.onPlay});

  final int minutes;

  /// Null trên iOS, vì hệ điều hành không cho ứng dụng tự mở lại trò chơi.
  final VoidCallback? onPlay;

  @override
  Widget build(BuildContext context) => _Message(
    title: 'Giỏi quá!',
    body: onPlay == null
        ? 'Bé được chơi thêm $minutes phút. Mở lại trò chơi để chơi tiếp nhé.'
        : 'Bé được chơi thêm $minutes phút.',
    action: onPlay == null
        ? null
        : FilledButton(style: sunButton, onPressed: onPlay, child: const Text('Chơi tiếp')),
  );
}

class _Message extends StatelessWidget {
  const _Message({required this.title, required this.body, required this.action});

  final String title;
  final String body;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Column(
        children: [
          Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, color: Colors.white),
          ),
          const SizedBox(height: 12),
          Text(
            body,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 20, color: Color(0xFFCFE5DA)),
          ),
          const SizedBox(height: 32),
          ?action,
        ],
      ),
    ),
  );
}
