import 'package:clock_learning/utils/minute_reading.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const expected = <int, String>{
    0: 'れいふん',
    1: 'いっぷん',
    2: 'にふん',
    3: 'さんぷん',
    4: 'よんぷん',
    5: 'ごふん',
    6: 'ろっぷん',
    7: 'ななふん',
    8: 'はっぷん',
    9: 'きゅうふん',
    10: 'じゅっぷん',
    11: 'じゅういっぷん',
    12: 'じゅうにふん',
    13: 'じゅうさんぷん',
    14: 'じゅうよんぷん',
    15: 'じゅうごふん',
    16: 'じゅうろっぷん',
    17: 'じゅうななふん',
    18: 'じゅうはっぷん',
    19: 'じゅうきゅうふん',
    20: 'にじゅっぷん',
    21: 'にじゅういっぷん',
    22: 'にじゅうにふん',
    23: 'にじゅうさんぷん',
    24: 'にじゅうよんぷん',
    25: 'にじゅうごふん',
    26: 'にじゅうろっぷん',
    27: 'にじゅうななふん',
    28: 'にじゅうはっぷん',
    29: 'にじゅうきゅうふん',
    30: 'さんじゅっぷん',
    31: 'さんじゅういっぷん',
    32: 'さんじゅうにふん',
    33: 'さんじゅうさんぷん',
    34: 'さんじゅうよんぷん',
    35: 'さんじゅうごふん',
    36: 'さんじゅうろっぷん',
    37: 'さんじゅうななふん',
    38: 'さんじゅうはっぷん',
    39: 'さんじゅうきゅうふん',
    40: 'よんじゅっぷん',
    41: 'よんじゅういっぷん',
    42: 'よんじゅうにふん',
    43: 'よんじゅうさんぷん',
    44: 'よんじゅうよんぷん',
    45: 'よんじゅうごふん',
    46: 'よんじゅうろっぷん',
    47: 'よんじゅうななふん',
    48: 'よんじゅうはっぷん',
    49: 'よんじゅうきゅうふん',
    50: 'ごじゅっぷん',
    51: 'ごじゅういっぷん',
    52: 'ごじゅうにふん',
    53: 'ごじゅうさんぷん',
    54: 'ごじゅうよんぷん',
    55: 'ごじゅうごふん',
    56: 'ごじゅうろっぷん',
    57: 'ごじゅうななふん',
    58: 'ごじゅうはっぷん',
    59: 'ごじゅうきゅうふん',
  };

  group('minuteReading', () {
    test('0〜59 の全件を網羅している', () {
      expect(expected.keys, List.generate(60, (i) => i));
    });

    for (final entry in expected.entries) {
      test('${entry.key}分 → ${entry.value}', () {
        expect(minuteReading(entry.key), entry.value);
      });
    }
  });

  group('minuteSuffix / minuteLabel', () {
    for (final entry in expected.entries) {
      final suffix = entry.value.endsWith('ぷん') ? 'ぷん' : 'ふん';
      test('${entry.key}分 → ${entry.key}$suffix', () {
        expect(minuteSuffix(entry.key), suffix);
        expect(minuteLabel(entry.key), '${entry.key}$suffix');
      });
    }
  });

  test('範囲外は RangeError', () {
    expect(() => minuteSuffix(-1), throwsRangeError);
    expect(() => minuteSuffix(60), throwsRangeError);
    expect(() => minuteReading(60), throwsRangeError);
  });
}
