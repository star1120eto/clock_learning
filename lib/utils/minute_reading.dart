/// 分（0〜59）の読みに関するユーティリティ。
///
/// 日本語の「分」は数字によって「ふん」と「ぷん」が変わる。
/// 一の位で決まり、1・3・4・6・8・0（10, 20, …）は「ぷん」、
/// 2・5・7・9 は「ふん」になる（例: 1 いっぷん, 2 にふん, 10 じゅっぷん）。
/// 0 分だけは「れいふん」と読むため「ふん」を返す。
library;

const _ones = ['', 'いち', 'に', 'さん', 'よん', 'ご', 'ろく', 'なな', 'はち', 'きゅう'];

/// [minute] の後ろに付ける助数詞（「ふん」または「ぷん」）を返す。
///
/// 数字表示を保ったまま「15ふん」「10ぷん」のように表示するときに使う。
String minuteSuffix(int minute) {
  _checkRange(minute);
  if (minute == 0) return 'ふん';
  switch (minute % 10) {
    case 1:
    case 3:
    case 4:
    case 6:
    case 8:
    case 0:
      return 'ぷん';
    default:
      return 'ふん';
  }
}

/// 数字と助数詞をつなげた表記（例: "1ぷん", "15ふん"）を返す。
String minuteLabel(int minute) => '$minute${minuteSuffix(minute)}';

/// [minute] の読みをすべてひらがなで返す（例: 1 → "いっぷん", 20 → "にじゅっぷん"）。
String minuteReading(int minute) {
  _checkRange(minute);
  if (minute == 0) return 'れいふん';
  final tens = minute ~/ 10;
  final ones = minute % 10;
  final tensPart = switch (tens) {
    0 => '',
    1 => 'じゅう',
    _ => '${_ones[tens]}じゅう',
  };
  if (ones == 0) {
    // 10, 20, … はじゅう → じゅっ に促音化する
    return tens == 1 ? 'じゅっぷん' : '${_ones[tens]}じゅっぷん';
  }
  final onesPart = switch (ones) {
    1 => 'いっ',
    6 => 'ろっ',
    8 => 'はっ',
    _ => _ones[ones],
  };
  return '$tensPart$onesPart${minuteSuffix(minute)}';
}

void _checkRange(int minute) {
  if (minute < 0 || minute > 59) {
    throw RangeError.range(minute, 0, 59, 'minute');
  }
}
