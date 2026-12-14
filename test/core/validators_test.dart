import 'package:flutter_test/flutter_test.dart';
import 'package:sales_orders_flutter/core/validators.dart';

void main() {
  group('validators', () {
    test('validateNotBlank rejects empty and whitespace-only values', () {
      expect(validateNotBlank(null, fieldName: 'Name'), isNotNull);
      expect(validateNotBlank('   ', fieldName: 'Name'), isNotNull);
      expect(validateNotBlank('Ana', fieldName: 'Name'), isNull);
      expect(validateNotBlank('abcd', fieldName: 'Name', maxLength: 3), isNotNull);
    });

    test('parseNonNegativePrice rejects blank, negative, and non-numeric inputs', () {
      expect(parseNonNegativePrice(''), isNull);
      expect(parseNonNegativePrice('-1'), isNull);
      expect(parseNonNegativePrice('abc'), isNull);
      expect(parseNonNegativePrice('0'), 0.0);
      expect(parseNonNegativePrice('123.45'), 123.45);
    });

    test('parsePositiveInteger rejects zero, negatives, and decimals', () {
      expect(parsePositiveInteger('0'), isNull);
      expect(parsePositiveInteger('-2'), isNull);
      expect(parsePositiveInteger('1.5'), isNull);
      expect(parsePositiveInteger('100001'), isNull);
      expect(parsePositiveInteger('1'), 1);
      expect(parsePositiveInteger('42'), 42);
    });
  });
}
