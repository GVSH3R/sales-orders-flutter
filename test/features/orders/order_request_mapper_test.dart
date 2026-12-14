import 'package:flutter_test/flutter_test.dart';
import 'package:sales_orders_flutter/features/orders/order_models.dart';
import 'package:sales_orders_flutter/features/orders/order_request_mapper.dart';

void main() {
  group('order_request_mapper', () {
    test('isIsoDate and toApiDate validate and convert yyyy-MM-dd to dd/MM/yyyy', () {
      expect(isIsoDate('2026-12-13'), isTrue);
      expect(isIsoDate('2026-02-30'), isFalse);
      expect(isIsoDate('13/12/2026'), isFalse);
      expect(toApiDate('2026-12-13'), '13/12/2026');
      expect(() => toApiDate('bad-date'), throwsArgumentError);
    });

    test('parseOrderId rejects non-numeric and zero IDs', () {
      expect(parseOrderId('abc'), isNull);
      expect(parseOrderId('0'), isNull);
      expect(parseOrderId('-5'), isNull);
      expect(parseOrderId('12'), 12);
    });

    test('getLineError catches missing catalog selection, blank manual name, and null price', () {
      expect(
        getLineError(const OrderLineDraft(source: LineSource.catalog, itemId: null, quantity: 1)),
        isNotNull,
      );
      expect(
        getLineError(
          const OrderLineDraft(source: LineSource.manual, name: '   ', price: 10, quantity: 1),
        ),
        isNotNull,
      );
      expect(
        getLineError(
          const OrderLineDraft(source: LineSource.manual, name: 'Service', price: null, quantity: 1),
        ),
        isNotNull,
      );
      expect(
        getLineError(
          const OrderLineDraft(source: LineSource.catalog, itemId: 1, quantity: 2),
        ),
        isNull,
      );
    });

    test('toCreateOrderRequest trims strings and builds catalog + manual payloads', () {
      final request = toCreateOrderRequest(
        customerName: '  Ana Lopez  ',
        lines: const [
          OrderLineDraft(source: LineSource.catalog, itemId: 1, quantity: 2),
          OrderLineDraft(source: LineSource.manual, name: '  Delivery  ', price: 50, quantity: 1),
        ],
      );

      expect(request.toJson(), {
        'customerName': 'Ana Lopez',
        'items': [
          {'itemId': 1, 'quantity': 2},
          {'name': 'Delivery', 'price': 50.0, 'quantity': 1},
        ],
      });
    });
  });
}
