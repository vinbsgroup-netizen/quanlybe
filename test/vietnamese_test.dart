import 'package:flutter_test/flutter_test.dart';
import 'package:quanlybe/exercises/speech_match.dart';
import 'package:quanlybe/exercises/vietnamese.dart';

void main() {
  test('đọc số thành chữ', () {
    const expected = {
      0: 'không',
      5: 'năm',
      10: 'mười',
      11: 'mười một',
      14: 'mười bốn',
      15: 'mười lăm',
      20: 'hai mươi',
      21: 'hai mươi mốt',
      24: 'hai mươi tư',
      25: 'hai mươi lăm',
      100: 'một trăm',
      105: 'một trăm linh năm',
      110: 'một trăm mười',
      115: 'một trăm mười lăm',
      321: 'ba trăm hai mươi mốt',
      1000: 'một nghìn',
      1005: 'một nghìn không trăm linh năm',
      1015: 'một nghìn không trăm mười lăm',
      9999: 'chín nghìn chín trăm chín mươi chín',
      21000: 'hai mươi mốt nghìn',
    };
    expected.forEach((n, words) => expect(numberToWords(n), words, reason: '$n'));
  });

  test('bỏ dấu', () {
    expect(stripMarks('đồng hồ'), 'dong ho');
    expect(stripMarks('quyển sách'), 'quyen sach');
  });

  test('tạo từ sai chính tả khác từ gốc và cùng phần chữ', () {
    final wrong = misspellings('con mèo');
    expect(wrong, containsAll(['con méo', 'con mẻo', 'con mẽo', 'con mẹo']));
    expect(wrong, isNot(contains('con mèo')));
    // "vịt" kết thúc bằng t nên chỉ có thể nhầm sang thanh sắc.
    expect(misspellings('con vịt'), ['con vít']);
  });

  group('nghe số', () {
    test('mọi số tự khớp với cách đọc chuẩn và với dạng chữ số', () {
      for (var n = 0; n <= 9999; n++) {
        expect(matchesNumber(numberToWords(n), n), isTrue, reason: '$n');
        expect(matchesNumber('$n', n), isTrue, reason: '$n');
      }
    });

    test('không nhận nhầm số khác', () {
      for (var target = 0; target <= 120; target++) {
        for (var said = 0; said <= 120; said++) {
          if (said == target) continue;
          expect(
            matchesNumber(numberToWords(said), target),
            isFalse,
            reason: 'nói $said, cần $target',
          );
        }
      }
    });

    test('chấp nhận cách nói thường ngày', () {
      expect(matchesNumber('bốn bảy', 47), isTrue);
      expect(matchesNumber('số bốn mươi bảy ạ', 47), isTrue);
      expect(matchesNumber('bốn mươi bảy bốn mươi bảy', 47), isTrue);
      expect(matchesNumber('hai mươi bốn', 24), isTrue);
      expect(matchesNumber('một trăm lẻ năm', 105), isTrue);
      expect(matchesNumber('hai ngàn không trăm lẻ một', 2001), isTrue);
      expect(matchesNumber('1.250', 1250), isTrue);
      expect(matchesNumber('4 7', 47), isTrue);
    });

    test('nói một phần của số thì không tính', () {
      expect(matchesNumber('hai', 20), isFalse);
      expect(matchesNumber('hai mươi ba', 20), isFalse);
      expect(matchesNumber('một trăm bốn mươi bảy', 47), isFalse);
      expect(matchesNumber('147', 47), isFalse);
      expect(matchesNumber('', 5), isFalse);
    });
  });

  group('nghe chữ', () {
    test('đúng và gần đúng', () {
      expect(matchesText('Con mèo', 'con mèo'), isTrue);
      expect(matchesText('đây là con mèo', 'con mèo'), isTrue);
      expect(matchesText('con meo', 'con mèo'), isTrue);
      expect(matchesText('mẹ nấu cơm cho cả', 'Mẹ nấu cơm cho cả nhà.'), isTrue);
    });

    test('sai', () {
      expect(matchesText('con chó', 'con mèo'), isFalse);
      expect(matchesText('con', 'con mèo'), isFalse);
      expect(matchesText('mẹ nấu', 'Mẹ nấu cơm cho cả nhà.'), isFalse);
      expect(matchesText('', 'con mèo'), isFalse);
    });
  });
}
