const double maxItemPrice = 9999999999.99;
const int maxLineQuantity = 100000;

String? validateNotBlank(String? value, {required String fieldName, int? maxLength}) {
  final trimmed = value?.trim() ?? '';
  if (trimmed.isEmpty) {
    return '$fieldName is required.';
  }
  if (maxLength != null && trimmed.length > maxLength) {
    return '$fieldName cannot exceed $maxLength characters.';
  }
  return null;
}

double? parseNonNegativePrice(String? raw) {
  final trimmed = raw?.trim() ?? '';
  if (trimmed.isEmpty) {
    return null;
  }
  final parsed = double.tryParse(trimmed);
  if (parsed == null || !parsed.isFinite || parsed < 0 || parsed > maxItemPrice) {
    return null;
  }
  return parsed;
}

String? validateNonNegativePrice(String? raw) {
  return parseNonNegativePrice(raw) == null
      ? 'Enter a valid price (0 or higher).'
      : null;
}

int? parsePositiveInteger(String? raw) {
  final trimmed = raw?.trim() ?? '';
  if (trimmed.isEmpty || !RegExp(r'^\d+$').hasMatch(trimmed)) {
    return null;
  }
  final parsed = int.tryParse(trimmed);
  if (parsed == null || parsed < 1 || parsed > maxLineQuantity) {
    return null;
  }
  return parsed;
}

String? validatePositiveInteger(String? raw) {
  return parsePositiveInteger(raw) == null
      ? 'Quantity must be a whole number between 1 and $maxLineQuantity.'
      : null;
}
