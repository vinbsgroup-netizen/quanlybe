import 'package:flutter/material.dart';

import '../core/voice.dart';
import '../exercises/exercise.dart';
import '../theme.dart';
import 'number_keys.dart';

enum ExerciseOutcome {
  correct,
  wrong,

  /// Máy không nghe được, cần đổi sang dạng chọn đáp án.
  cannotHear,
}

/// [given] là điều bé đã đọc, đã bấm hoặc đã chọn.
typedef OutcomeCallback = void Function(ExerciseOutcome outcome, [String? given]);

/// Hiện một bài tập và nhận câu trả lời. Màn khoá quyết định đi tiếp thế nào.
class ExerciseView extends StatelessWidget {
  const ExerciseView({
    super.key,
    required this.exercise,
    required this.voice,
    required this.outcome,
    required this.onOutcome,
  });

  final Exercise exercise;
  final Voice voice;
  final ExerciseOutcome? outcome;
  final OutcomeCallback onOutcome;

  /// Bài tập dùng chữ cho người tập đọc; nút bấm vẫn dùng chữ giao diện như phần còn lại.
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(textTheme: theme.textTheme.apply(fontFamily: readingFont)),
      child: DefaultTextStyle.merge(
        style: const TextStyle(fontFamily: readingFont),
        child: Builder(builder: _content),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final exercise = this.exercise;
    final done = outcome != null;
    return Column(
      children: [
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Column(
                  children: [
                    _Instruction(text: exercise.instruction, voice: voice),
                    const SizedBox(height: 16),
                    if (exercise.picture case final picture?)
                      Text(
                        picture,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: picture.length > 4 ? 40 : 96, height: 1.3),
                      ),
                    if (exercise.prompt.isNotEmpty)
                      Text(
                        exercise.prompt,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: exercise.prompt.length > 20 ? 34 : 60,
                          fontWeight: FontWeight.w700,
                          height: 1.35,
                        ),
                      ),
                    const SizedBox(height: 24),
                    switch (exercise) {
                      SpeakExercise() => _SpeakAnswer(
                        exercise: exercise,
                        voice: voice,
                        enabled: !done,
                        onOutcome: onOutcome,
                      ),
                      TypeExercise() => _TypeAnswer(
                        exercise: exercise,
                        enabled: !done,
                        onOutcome: onOutcome,
                      ),
                      ChooseExercise() => _ChooseAnswer(
                        exercise: exercise,
                        enabled: !done,
                        onOutcome: onOutcome,
                      ),
                    },
                  ],
                ),
              ),
            ),
          ),
        ),
        _Feedback(outcome: outcome, solution: exercise.solution),
      ],
    );
  }
}

class _Instruction extends StatelessWidget {
  const _Instruction({required this.text, required this.voice});

  final String text;
  final Voice voice;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisAlignment: MainAxisAlignment.center,
    children: [
      Flexible(
        child: Text(
          text,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 20, color: Palette.muted),
        ),
      ),
      IconButton(
        onPressed: () => voice.say(text),
        tooltip: 'Nghe câu hỏi',
        icon: const Icon(Icons.volume_up_rounded),
      ),
    ],
  );
}

class _Feedback extends StatelessWidget {
  const _Feedback({required this.outcome, required this.solution});

  final ExerciseOutcome? outcome;
  final String solution;

  @override
  Widget build(BuildContext context) {
    final correct = outcome == ExerciseOutcome.correct;
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.bottomCenter,
      child: outcome == null
          ? const SizedBox(width: double.infinity)
          : Semantics(
              liveRegion: true,
              child: Container(
                width: double.infinity,
                color: correct ? Palette.leaf : Palette.coral,
                padding: EdgeInsets.fromLTRB(24, 18, 24, 22 + MediaQuery.paddingOf(context).bottom),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      correct ? 'Đúng rồi!' : 'Chưa đúng. Đáp án là:',
                      style: TextStyle(
                        fontSize: correct ? 26 : 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                      ),
                    ),
                    if (!correct) ...[
                      Text(
                        solution,
                        style: const TextStyle(
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const Text(
                        'Bé làm thử bài khác nhé.',
                        style: TextStyle(fontSize: 16, color: Colors.white),
                      ),
                    ],
                  ],
                ),
              ),
            ),
    );
  }
}

class _SpeakAnswer extends StatefulWidget {
  const _SpeakAnswer({
    required this.exercise,
    required this.voice,
    required this.enabled,
    required this.onOutcome,
  });

  final SpeakExercise exercise;
  final Voice voice;
  final bool enabled;
  final OutcomeCallback onOutcome;

  @override
  State<_SpeakAnswer> createState() => _SpeakAnswerState();
}

class _SpeakAnswerState extends State<_SpeakAnswer> {
  static const _maxMisreads = 3;

  bool _listening = false;
  int _misreads = 0;
  int _unclear = 0;
  String _message = 'Nhấn nút rồi đọc to, rõ từng tiếng';

  Future<void> _listen() async {
    setState(() {
      _listening = true;
      _message = 'Đang nghe bé đọc…';
    });
    await widget.voice.listen(onHeard: _onHeard, onProblem: _onProblem);
  }

  void _onHeard(List<String> guesses, {required bool isFinal}) {
    if (!mounted || !widget.enabled || guesses.isEmpty) return;
    if (guesses.any(widget.exercise.accepts)) {
      widget.voice.stopListening();
      setState(() {
        _listening = false;
        _message = 'Bé đọc: “${guesses.first}”';
      });
      widget.onOutcome(ExerciseOutcome.correct, guesses.firstWhere(widget.exercise.accepts));
      return;
    }
    if (!isFinal) {
      setState(() => _message = guesses.first);
      return;
    }
    if (guesses.first.trim().isEmpty) {
      _onProblem(HearingProblem.unclear);
      return;
    }
    _misreads++;
    setState(() {
      _listening = false;
      _message = 'Máy nghe thành “${guesses.first}”. Bé đọc lại nhé';
    });
    if (_misreads >= _maxMisreads) widget.onOutcome(ExerciseOutcome.wrong, guesses.first);
  }

  void _onProblem(HearingProblem problem) {
    if (!mounted || !widget.enabled) return;
    if (problem == HearingProblem.unavailable) {
      widget.onOutcome(ExerciseOutcome.cannotHear);
      return;
    }
    _unclear++;
    setState(() {
      _listening = false;
      _message = 'Chưa nghe rõ. Bé đọc to hơn một chút nhé';
    });
  }

  @override
  Widget build(BuildContext context) {
    final canPress = widget.enabled && !_listening;
    return Column(
      children: [
        Semantics(
          button: true,
          label: 'Nhấn để đọc',
          child: Material(
            color: _listening ? Palette.leaf : Palette.sun,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: canPress ? _listen : null,
              child: SizedBox.square(
                dimension: 104,
                child: _listening
                    ? const Padding(
                        padding: EdgeInsets.all(30),
                        child: CircularProgressIndicator(color: Colors.white, strokeWidth: 5),
                      )
                    : const Icon(Icons.mic_rounded, size: 52, color: Palette.ink),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Semantics(
          liveRegion: true,
          child: Text(
            _message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 18, color: Palette.muted),
          ),
        ),
        // Bé đã tự đọc vài lần chưa được thì mới cho nghe mẫu.
        if (_misreads >= 2)
          TextButton.icon(
            onPressed: canPress ? () => widget.voice.say(widget.exercise.solution) : null,
            icon: const Icon(Icons.volume_up_rounded),
            label: const Text('Nghe đọc mẫu'),
          ),
        if (_unclear >= 2)
          TextButton(
            onPressed: canPress ? () => widget.onOutcome(ExerciseOutcome.cannotHear) : null,
            child: const Text('Đổi sang bài chọn đáp án'),
          ),
      ],
    );
  }
}

class _TypeAnswer extends StatefulWidget {
  const _TypeAnswer({required this.exercise, required this.enabled, required this.onOutcome});

  final TypeExercise exercise;
  final bool enabled;
  final OutcomeCallback onOutcome;

  @override
  State<_TypeAnswer> createState() => _TypeAnswerState();
}

class _TypeAnswerState extends State<_TypeAnswer> {
  static const _maxDigits = 4;

  String _typed = '';
  bool _retrying = false;

  void _submit() {
    if (!widget.enabled || _typed.isEmpty) return;
    if (int.parse(_typed) == widget.exercise.answer) {
      widget.onOutcome(ExerciseOutcome.correct, _typed);
    } else if (_retrying) {
      widget.onOutcome(ExerciseOutcome.wrong, _typed);
    } else {
      setState(() {
        _retrying = true;
        _typed = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Container(
        width: 200,
        height: 72,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _retrying ? Palette.coral : Palette.leaf, width: 3),
        ),
        child: Text(
          _typed,
          style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, height: 1.2),
        ),
      ),
      SizedBox(
        height: 32,
        child: _retrying && _typed.isEmpty
            ? const Center(
                child: Text(
                  'Chưa đúng, bé tính lại nhé',
                  style: TextStyle(fontSize: 16, color: Palette.coral),
                ),
              )
            : null,
      ),
      NumberKeys(
        onDigit: (digit) {
          if (widget.enabled && _typed.length < _maxDigits) setState(() => _typed += digit);
        },
        onDelete: () {
          if (widget.enabled && _typed.isNotEmpty) {
            setState(() => _typed = _typed.substring(0, _typed.length - 1));
          }
        },
        onSubmit: _submit,
      ),
    ],
  );
}

class _ChooseAnswer extends StatefulWidget {
  const _ChooseAnswer({required this.exercise, required this.enabled, required this.onOutcome});

  final ChooseExercise exercise;
  final bool enabled;
  final OutcomeCallback onOutcome;

  @override
  State<_ChooseAnswer> createState() => _ChooseAnswerState();
}

class _ChooseAnswerState extends State<_ChooseAnswer> {
  String? _picked;

  void _pick(String choice) {
    setState(() => _picked = choice);
    widget.onOutcome(
      choice == widget.exercise.solution ? ExerciseOutcome.correct : ExerciseOutcome.wrong,
      choice,
    );
  }

  Color _colorOf(String choice) {
    if (_picked == null) return Colors.white;
    if (choice == widget.exercise.solution) return Palette.leaf;
    return choice == _picked ? Palette.coral : Colors.white;
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      for (final choice in widget.exercise.choices)
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: SizedBox(
            width: double.infinity,
            child: Material(
              color: _colorOf(choice),
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: widget.enabled ? () => _pick(choice) : null,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Text(
                    choice,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w700,
                      color: _colorOf(choice) == Colors.white ? Palette.ink : Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
    ],
  );
}
