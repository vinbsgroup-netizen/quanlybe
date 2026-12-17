import 'dart:math';

import 'exercise.dart';
import 'vietnamese.dart';
import 'word_bank.dart';

/// Sinh bài tập theo lớp. Truyền [random] cố định để kiểm thử.
class ExerciseGenerator {
  ExerciseGenerator(this.level, {Random? random}) : _random = random ?? Random();

  final Level level;
  final Random _random;
  String? _lastPrompt;

  /// Thứ tự dạng bài của một lượt. Đi hết các dạng rồi mới lặp lại, nên lượt ba bài luôn có đủ đọc
  /// số, đọc chữ và phép tính.
  List<ExerciseKind> plan(int count, Set<ExerciseKind> kinds) {
    final order = [...kinds]..shuffle(_random);
    return [for (var i = 0; i < count; i++) order[i % order.length]];
  }

  /// [speech] là false khi máy không nghe được tiếng Việt, lúc đó bài đọc chuyển sang chọn đáp án.
  Exercise next(ExerciseKind kind, {required bool speech}) {
    Exercise exercise;
    var attempts = 0;
    do {
      exercise = switch (kind) {
        ExerciseKind.readNumber => speech ? _speakNumber() : _chooseNumber(),
        ExerciseKind.readText => speech ? _speakText() : _chooseText(),
        ExerciseKind.math => _math(),
      };
      // So cả đề lẫn đáp án, vì bài nhìn hình chọn từ có cùng một đề trống.
    } while ('${exercise.prompt}|${exercise.solution}' == _lastPrompt && ++attempts < 10);
    _lastPrompt = '${exercise.prompt}|${exercise.solution}';
    return exercise;
  }

  /// Số ngẫu nhiên trong đoạn [low]..[high], tính cả hai đầu.
  int _between(int low, int high) => low + _random.nextInt(high - low + 1);

  T _pick<T>(List<T> items) => items[_random.nextInt(items.length)];

  // --- Đọc số ---

  int _numberToRead() => switch (level) {
    Level.preschool => _between(0, 10),
    Level.grade1 => _between(10, 99),
    Level.grade2 => _between(100, 999),
    Level.grade3 => _between(1000, 9999),
  };

  Exercise _speakNumber() {
    final n = _numberToRead();
    return SpeakExercise.number(prompt: _display(n), solution: numberToWords(n), value: n);
  }

  Exercise _chooseNumber() {
    if (level == Level.preschool) return _countPictures();
    final n = _numberToRead();
    final nearby = <int>{
      n + 1, n - 1, n + 10, n - 10, //
      int.parse('$n'.split('').reversed.join()),
      if (n >= 100) ...[n + 100, n - 100],
    }..removeWhere((x) => x == n || x < 0);
    return ChooseExercise(
      kind: ExerciseKind.readNumber,
      instruction: 'Số này đọc là gì?',
      prompt: _display(n),
      solution: numberToWords(n),
      choices: _withDistractors(numberToWords(n), nearby.map(numberToWords)),
    );
  }

  /// Bé mầm non chưa đọc được chữ, nên đếm hình rồi chọn số.
  Exercise _countPictures() {
    final n = _between(1, 10);
    final picture = _pick(const ['🍎', '⭐', '🎈', '🐟', '🌸']);
    return ChooseExercise(
      kind: ExerciseKind.readNumber,
      instruction: 'Có mấy hình? Bé đếm rồi chọn số',
      prompt: '',
      picture: List.filled(n, picture).join(' '),
      solution: '$n',
      choices: _withDistractors('$n', [
        for (var d = -3; d <= 3; d++)
          if (d != 0 && n + d >= 1) '${n + d}',
      ]),
    );
  }

  // --- Đọc chữ ---

  Exercise _speakText() {
    switch (level) {
      case Level.preschool:
        final entry = _pick(pictureWords);
        return SpeakExercise.text(prompt: entry.word, picture: entry.picture);
      case Level.grade1:
        final words = [for (final p in pictureWords) p.word, ...phrases];
        return SpeakExercise.text(prompt: _pick(words));
      case Level.grade2:
        return SpeakExercise.text(prompt: _pick(shortSentences));
      case Level.grade3:
        return SpeakExercise.text(prompt: _pick(longSentences));
    }
  }

  Exercise _chooseText() {
    final spelling = level == Level.grade2 || level == Level.grade3;
    // Bài chính tả cần từ đủ dấu để tạo được ba đáp án sai.
    final pool = spelling
        ? pictureWords.where((p) => misspellings(p.word).length >= 3).toList()
        : pictureWords;
    final entry = _pick(pool);
    return ChooseExercise(
      kind: ExerciseKind.readText,
      instruction: spelling ? 'Từ nào viết đúng?' : 'Đây là gì? Bé chọn từ đúng',
      prompt: '',
      picture: entry.picture,
      solution: entry.word,
      choices: _withDistractors(
        entry.word,
        spelling
            ? misspellings(entry.word)
            : pictureWords.map((p) => p.word).where((w) => w != entry.word),
      ),
    );
  }

  // --- Phép tính ---

  Exercise _math() => switch (level) {
    Level.preschool => _random.nextBool() ? _add(10) : _subtract(10),
    Level.grade1 => _random.nextBool() ? _add(20) : _subtract(20),
    Level.grade2 => switch (_random.nextInt(4)) {
      0 => _multiply(const [2, 5]),
      1 => _divide(const [2, 5]),
      2 => _add(100),
      _ => _subtract(100),
    },
    Level.grade3 => switch (_random.nextInt(4)) {
      0 => _multiply(const [3, 4, 6, 7, 8, 9]),
      1 => _divide(const [3, 4, 6, 7, 8, 9]),
      2 => _add(1000),
      _ => _subtract(1000),
    },
  };

  Exercise _add(int max) {
    final total = _between(max ~/ 4, max);
    final a = _between(1, total - 1);
    return _equation('${_display(a)} + ${_display(total - a)}', total);
  }

  Exercise _subtract(int max) {
    final a = _between(max ~/ 4, max);
    final b = _between(1, a);
    return _equation('${_display(a)} − ${_display(b)}', a - b);
  }

  Exercise _multiply(List<int> tables) {
    final a = _pick(tables);
    final b = _between(2, 9);
    return _equation('$a × $b', a * b);
  }

  Exercise _divide(List<int> tables) {
    final divisor = _pick(tables);
    final quotient = _between(2, 9);
    return _equation('${divisor * quotient} : $divisor', quotient);
  }

  Exercise _equation(String expression, int answer) => TypeExercise(
    prompt: '$expression = ?',
    answer: answer,
    solution: '$expression = ${_display(answer)}',
  );

  // --- Chung ---

  List<String> _withDistractors(String correct, Iterable<String> wrong) {
    final pool = wrong.toSet().toList()..shuffle(_random);
    return [correct, ...pool.take(3)]..shuffle(_random);
  }

  /// Tách hàng nghìn bằng khoảng trắng như trong sách giáo khoa.
  static String _display(int n) =>
      n < 1000 ? '$n' : '${n ~/ 1000} ${(n % 1000).toString().padLeft(3, '0')}';
}
