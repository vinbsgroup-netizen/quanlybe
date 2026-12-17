/// So khớp điều máy nghe được với bài đọc. Giọng trẻ nhỏ khó nhận chính xác, nên có nới tay ở
/// những chỗ máy hay nhầm, nhưng không nới tới mức đọc bừa cũng đúng.
library;

import 'vietnamese.dart';

List<String> _tokens(String text) => text
    .toLowerCase()
    .replaceAll(RegExp(r'''[.,!?;:"'“”‘’…\-]'''), ' ')
    .split(RegExp(r'\s+'))
    .where((t) => t.isNotEmpty)
    .toList();

/// Các cách gọi khác nhau của cùng một chữ số, đưa về một dạng.
const _numberSynonyms = {
  'mốt': 'một', 'tư': 'bốn', 'lăm': 'năm', 'nhăm': 'năm', 'bẩy': 'bảy', //
  'lẻ': 'linh', 'ngàn': 'nghìn', 'mười': 'mươi',
};

const _numberWords = {
  'không', 'một', 'hai', 'ba', 'bốn', 'năm', 'sáu', 'bảy', 'tám', 'chín', //
  'mươi', 'trăm', 'linh', 'nghìn',
};

List<String> _canonicalNumber(String text) =>
    _tokens(text).map((t) => _numberSynonyms[t] ?? t).toList();

bool matchesNumber(String heard, int target) {
  // Máy thường trả về chữ số: "47", "1.250" hoặc "4 7".
  final compact = heard.replaceAllMapped(RegExp(r'(?<=\d)[ .,]+(?=\d)'), (_) => '');
  if (RegExp(r'\d+').allMatches(compact).any((m) => int.tryParse(m[0]!) == target)) return true;

  final spoken = _canonicalNumber(heard);
  final full = _canonicalNumber(numberToWords(target));
  if (_containsNumber(spoken, full)) return true;

  // Nói tắt "bốn bảy" cho 47. Không áp dụng cho số tròn chục, vì "hai" không phải là 20.
  final shortForm = target > 20 && target < 100 && target % 10 != 0;
  return shortForm && _containsNumber(spoken, [full.first, full.last]);
}

/// Tìm [target] trong [spoken] như một số trọn vẹn: "hai mươi" nằm trong "hai mươi ba" không tính.
bool _containsNumber(List<String> spoken, List<String> target) {
  bool isNumberAt(int i) => i >= 0 && i < spoken.length && _numberWords.contains(spoken[i]);

  for (var start = 0; start + target.length <= spoken.length; start++) {
    if (!_matchesAt(spoken, target, start)) continue;
    // Bé hay đọc lặp lại cùng một số hai, ba lần; nhảy qua các lần lặp rồi mới xét biên.
    var end = start + target.length;
    while (_matchesAt(spoken, target, end)) {
      end += target.length;
    }
    if (!isNumberAt(start - 1) && !isNumberAt(end)) return true;
  }
  return false;
}

bool _matchesAt(List<String> spoken, List<String> target, int start) {
  if (start + target.length > spoken.length) return false;
  for (var i = 0; i < target.length; i++) {
    if (spoken[start + i] != target[i]) return false;
  }
  return true;
}

bool matchesText(String heard, String target) {
  final spoken = _tokens(heard);
  final wanted = _tokens(target);
  for (var start = 0; start + wanted.length <= spoken.length; start++) {
    if (_matchesAt(spoken, wanted, start)) return true;
  }

  // Cụm hai tiếng: chấp nhận máy nghe nhầm dấu, miễn là phần chữ đúng.
  if (wanted.length == 2) {
    final plainSpoken = spoken.map(stripMarks).toList();
    final plainWanted = wanted.map(stripMarks).toList();
    for (var start = 0; start + 2 <= plainSpoken.length; start++) {
      if (_matchesAt(plainSpoken, plainWanted, start)) return true;
    }
  }

  // Câu dài: đúng từ ba phần tư số tiếng trở lên, theo đúng thứ tự.
  return wanted.length >= 3 && _commonInOrder(spoken, wanted) >= wanted.length * 0.75;
}

/// Độ dài dãy con chung dài nhất.
int _commonInOrder(List<String> a, List<String> b) {
  var previous = List.filled(b.length + 1, 0);
  for (final word in a) {
    final row = List.filled(b.length + 1, 0);
    for (var j = 1; j <= b.length; j++) {
      row[j] = word == b[j - 1]
          ? previous[j - 1] + 1
          : (previous[j] > row[j - 1] ? previous[j] : row[j - 1]);
    }
    previous = row;
  }
  return previous.last;
}
