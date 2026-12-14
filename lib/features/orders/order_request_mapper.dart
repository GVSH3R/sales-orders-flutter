import '../../core/validators.dart';
import 'order_models.dart';

final _isoDatePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');

bool isIsoDate(String? value) {
  if (value == null || !_isoDatePattern.hasMatch(value)) {
    return false;
  }
  final parts = value.split('-');
  final year = int.parse(parts[0]);
  final month = int.parse(parts[1]);
  final day = int.parse(parts[2]);
  final parsed = DateTime.utc(year, month, day);
  return parsed.year == year && parsed.month == month && parsed.day == day;
}

/// Converts `yyyy-MM-dd` (ISO) to `dd/MM/yyyy` expected by the Spring Boot API.
String toApiDate(String isoDate) {
  if (!isIsoDate(isoDate)) {
    throw ArgumentError('Expected YYYY-MM-DD date, got "$isoDate"');
  }
  final parts = isoDate.split('-');
  return '${parts[2]}/${parts[1]}/${parts[0]}';
}

int? parseOrderId(String? raw) {
  if (raw == null || !RegExp(r'^[1-9]\d*$').hasMatch(raw.trim())) {
    return null;
  }
  return int.tryParse(raw.trim());
}

int parsePageParam(String? raw) {
  final parsed = int.tryParse(raw ?? '');
  return (parsed != null && parsed > 0) ? parsed : 0;
}

String? getLineError(OrderLineDraft line) {
  final quantity = line.quantity;
  if (quantity == null || quantity < 1 || quantity > maxLineQuantity) {
    return 'Quantity must be a whole number between 1 and $maxLineQuantity.';
  }

  if (line.source == LineSource.catalog) {
    if (line.itemId == null || line.itemId! < 1) {
      return 'Choose a catalog item.';
    }
    return null;
  }

  final name = line.name.trim();
  if (name.isEmpty) {
    return 'Manual item name is required.';
  }
  if (name.length > 200) {
    return 'Manual item name cannot exceed 200 characters.';
  }
  final price = line.price;
  if (price == null || !price.isFinite || price < 0 || price > maxItemPrice) {
    return 'Manual item price must be 0 or higher.';
  }
  return null;
}

bool hasInvalidLines(List<OrderLineDraft> lines) {
  if (lines.isEmpty) {
    return true;
  }
  return lines.any((line) => getLineError(line) != null);
}

CreateOrderRequest toCreateOrderRequest({
  required String customerName,
  required List<OrderLineDraft> lines,
}) {
  return CreateOrderRequest(
    customerName: customerName.trim(),
    items: lines.map((line) {
      if (line.source == LineSource.catalog) {
        return CreateOrderLinePayload(
          itemId: line.itemId,
          quantity: line.quantity!,
        );
      }
      return CreateOrderLinePayload(
        name: line.name.trim(),
        price: line.price!,
        quantity: line.quantity!,
      );
    }).toList(growable: false),
  );
}
