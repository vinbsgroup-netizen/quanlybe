import 'speech_match.dart';

enum ExerciseKind {
  readNumber('Đọc số'),
  readText('Đọc chữ'),
  math('Phép tính');

  const ExerciseKind(this.label);
  final String label;
}

enum Level {
  preschool('Mầm non', '4–5 tuổi'),
  grade1('Lớp 1', '6 tuổi'),
  grade2('Lớp 2', '7 tuổi'),
  grade3('Lớp 3', '8 tuổi');

  const Level(this.label, this.age);
  final String label;
  final String age;
}

/// Một bài tập. Kiểu trả lời quyết định giao diện: đọc to, bấm số, hoặc chọn đáp án.
sealed class Exercise {
  const Exercise({
    required this.kind,
    required this.instruction,
    required this.prompt,
    required this.solution,
    this.picture,
  });

  final ExerciseKind kind;
  final String instruction;

  /// Phần hiện to giữa màn hình. Rỗng nếu bài chỉ có hình.
  final String prompt;
  final String? picture;

  /// Đáp án để đọc mẫu và hiện ra khi bé làm sai.
  final String solution;

  /// Câu hỏi viết trên một dòng, cho bố mẹ xem lại.
  String get summary => [?picture, if (prompt.isNotEmpty) prompt].join(' ');
}

class SpeakExercise extends Exercise {
  const SpeakExercise.number({required super.prompt, required super.solution, required int value})
    : _number = value,
      super(kind: ExerciseKind.readNumber, instruction: 'Bé đọc to số này nhé');

  const SpeakExercise.text({required super.prompt, super.picture})
    : _number = null,
      super(kind: ExerciseKind.readText, instruction: 'Bé đọc to nhé', solution: prompt);

  final int? _number;

  bool accepts(String heard) {
    final number = _number;
    return number != null ? matchesNumber(heard, number) : matchesText(heard, prompt);
  }
}

class TypeExercise extends Exercise {
  const TypeExercise({required super.prompt, required this.answer, required super.solution})
    : super(kind: ExerciseKind.math, instruction: 'Bé tính xem bằng mấy');

  final int answer;
}

class ChooseExercise extends Exercise {
  const ChooseExercise({
    required super.kind,
    required super.instruction,
    required super.prompt,
    required super.solution,
    required this.choices,
    super.picture,
  });

  final List<String> choices;

  @override
  String get summary => '$instruction ${super.summary}';
}
