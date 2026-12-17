import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:quanlybe/exercises/exercise.dart';
import 'package:quanlybe/exercises/generator.dart';

void main() {
  for (final level in Level.values) {
    group(level.label, () {
      final generator = ExerciseGenerator(level, random: Random(7));

      test('bài đọc chấp nhận đúng lời giải của chính nó', () {
        for (final kind in [ExerciseKind.readNumber, ExerciseKind.readText]) {
          for (var i = 0; i < 300; i++) {
            final exercise = generator.next(kind, speech: true) as SpeakExercise;
            expect(exercise.accepts(exercise.solution), isTrue, reason: exercise.prompt);
          }
        }
      });

      test('bài chọn luôn có bốn đáp án khác nhau, trong đó có đáp án đúng', () {
        for (final kind in [ExerciseKind.readNumber, ExerciseKind.readText]) {
          for (var i = 0; i < 300; i++) {
            final exercise = generator.next(kind, speech: false) as ChooseExercise;
            expect(exercise.choices.toSet(), hasLength(4), reason: '${exercise.choices}');
            expect(exercise.choices, contains(exercise.solution));
          }
        }
      });

      test('phép tính ra đúng kết quả, không âm và không vượt quá chương trình', () {
        final max = {
          Level.preschool: 10,
          Level.grade1: 20,
          Level.grade2: 100,
          Level.grade3: 1000,
        }[level]!;
        for (var i = 0; i < 1000; i++) {
          final exercise = generator.next(ExerciseKind.math, speech: true) as TypeExercise;
          final match = RegExp(r'^(\d+) ([+−×:]) (\d+) = \?$')
              .firstMatch(exercise.prompt.replaceAll(RegExp(r'(?<=\d) (?=\d)'), ''))!;
          final a = int.parse(match[1]!);
          final b = int.parse(match[3]!);
          final expected = switch (match[2]!) {
            '+' => a + b,
            '−' => a - b,
            '×' => a * b,
            _ => a / b,
          };
          expect(exercise.answer, expected, reason: exercise.prompt);
          expect(exercise.answer, inInclusiveRange(0, max));
        }
      });

      test('không ra hai bài giống nhau liên tiếp', () {
        var last = '';
        for (var i = 0; i < 300; i++) {
          final e = generator.next(ExerciseKind.readText, speech: false);
          expect(e.solution, isNot(last));
          last = e.solution;
        }
      });
    });
  }

  test('lượt ba bài có đủ ba dạng', () {
    for (var seed = 0; seed < 50; seed++) {
      final plan = ExerciseGenerator(
        Level.grade1,
        random: Random(seed),
      ).plan(3, ExerciseKind.values.toSet());
      expect(plan.toSet(), ExerciseKind.values.toSet());
    }
  });

  test('chỉ bật một dạng thì lặp lại dạng đó', () {
    final plan = ExerciseGenerator(Level.grade1).plan(4, {ExerciseKind.math});
    expect(plan, List.filled(4, ExerciseKind.math));
  });
}
