/// Tiện ích tiếng Việt: đọc số thành chữ, bỏ dấu, đổi dấu thanh.
library;

const _digits = [
  'không', 'một', 'hai', 'ba', 'bốn', 'năm', 'sáu', 'bảy', 'tám', 'chín', //
];

/// Đọc số tự nhiên theo chuẩn sách tiểu học. Hỗ trợ từ 0 đến 999 999.
String numberToWords(int n) {
  assert(n >= 0 && n < 1000000);
  if (n == 0) return _digits[0];
  final thousands = n ~/ 1000;
  final rest = n % 1000;
  return [
    if (thousands > 0) '${_under1000(thousands, full: false)} nghìn',
    if (rest > 0) _under1000(rest, full: thousands > 0),
  ].join(' ');
}

/// [full] buộc đọc cả hàng trăm bằng 0, ví dụ 1 005 là "một nghìn không trăm linh năm".
String _under1000(int n, {required bool full}) {
  final hundreds = n ~/ 100;
  final rest = n % 100;
  final hasHundreds = hundreds > 0 || full;
  return [
    if (hasHundreds) '${_digits[hundreds]} trăm',
    if (rest >= 10)
      _tens(rest)
    else if (rest > 0)
      hasHundreds ? 'linh ${_digits[rest]}' : _digits[rest],
  ].join(' ');
}

String _tens(int n) {
  final tens = n ~/ 10;
  final unit = n % 10;
  final head = tens == 1 ? 'mười' : '${_digits[tens]} mươi';
  final tail = switch (unit) {
    0 => '',
    1 when tens > 1 => ' mốt',
    4 when tens > 1 => ' tư',
    5 => ' lăm',
    _ => ' ${_digits[unit]}',
  };
  return '$head$tail';
}

/// Mỗi nguyên âm kèm sáu thanh: ngang, huyền, sắc, hỏi, ngã, nặng.
const _toneRows = [
  'aàáảãạ', 'ăằắẳẵặ', 'âầấẩẫậ', 'eèéẻẽẹ', 'êềếểễệ', 'iìíỉĩị', //
  'oòóỏõọ', 'ôồốổỗộ', 'ơờớởỡợ', 'uùúủũụ', 'ưừứửữự', 'yỳýỷỹỵ',
];

const _baseLetters = {'ă': 'a', 'â': 'a', 'ê': 'e', 'ô': 'o', 'ơ': 'o', 'ư': 'u', 'đ': 'd'};

({String row, int tone})? _toneOf(String letter) {
  for (final row in _toneRows) {
    final tone = row.indexOf(letter);
    if (tone >= 0) return (row: row, tone: tone);
  }
  return null;
}

/// Bỏ mọi dấu: "con mèo" thành "con meo". Đầu vào phải là chữ thường.
String stripMarks(String text) => text.split('').map((letter) {
  final plain = _toneOf(letter)?.row[0] ?? letter;
  return _baseLetters[plain] ?? plain;
}).join();

/// Các cách viết sai dấu thanh của [word], dùng làm đáp án nhiễu cho bài chính tả.
///
/// Chỉ đổi thanh ở những tiếng đang có dấu. Tiếng kết thúc bằng c, ch, p, t chỉ đi được với thanh
/// sắc hoặc nặng, nên bỏ qua các dấu khác để đáp án nhiễu vẫn trông giống tiếng Việt thật.
List<String> misspellings(String word) {
  final letters = word.split('');
  final results = <String>{};
  for (var i = 0; i < letters.length; i++) {
    final found = _toneOf(letters[i]);
    if (found == null || found.tone == 0) continue;
    final syllableEnd = word.indexOf(' ', i);
    final syllable = word.substring(0, syllableEnd < 0 ? word.length : syllableEnd);
    final stopped = RegExp(r'(c|ch|p|t)$').hasMatch(syllable);
    for (final tone in stopped ? const [2, 5] : const [1, 2, 3, 4, 5]) {
      if (tone == found.tone) continue;
      results.add((List.of(letters)..[i] = found.row[tone]).join());
    }
  }
  return results.toList();
}
