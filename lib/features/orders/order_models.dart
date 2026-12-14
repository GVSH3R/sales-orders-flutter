class OrderLine {
  const OrderLine({
    required this.itemId,
    required this.name,
    required this.price,
    required this.quantity,
  });

  final int? itemId;
  final String name;
  final double price;
  final int quantity;

  factory OrderLine.fromJson(Map<String, dynamic> json) {
    return OrderLine(
      itemId: (json['itemId'] as num?)?.toInt(),
      name: (json['name'] as String?) ?? '',
      price: (json['price'] as num).toDouble(),
      quantity: (json['quantity'] as num).toInt(),
    );
  }
}

class Order {
  const Order({
    required this.id,
    required this.createdAt,
    required this.cancelledAt,
    required this.customerName,
    required this.items,
    required this.subtotal,
    required this.iva,
    required this.total,
  });

  final int id;
  final String createdAt;
  final String? cancelledAt;
  final String customerName;
  final List<OrderLine> items;
  final double subtotal;
  final double iva;
  final double total;

  bool get isCancelled => cancelledAt != null;

  factory Order.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final lines = rawItems is List
        ? rawItems
            .whereType<Map<String, dynamic>>()
            .map(OrderLine.fromJson)
            .toList(growable: false)
        : <OrderLine>[];
    return Order(
      id: (json['id'] as num).toInt(),
      createdAt: (json['createdAt'] as String?) ?? '',
      cancelledAt: json['cancelledAt'] as String?,
      customerName: (json['customerName'] as String?) ?? '',
      items: lines,
      subtotal: (json['subtotal'] as num).toDouble(),
      iva: (json['iva'] as num).toDouble(),
      total: (json['total'] as num).toDouble(),
    );
  }
}

enum LineSource { catalog, manual }

class OrderLineDraft {
  const OrderLineDraft({
    required this.source,
    this.itemId,
    this.name = '',
    this.price,
    this.quantity,
  });

  final LineSource source;
  final int? itemId;
  final String name;
  final double? price;
  final int? quantity;
}

class CreateOrderLinePayload {
  const CreateOrderLinePayload({
    this.itemId,
    this.name,
    this.price,
    required this.quantity,
  });

  final int? itemId;
  final String? name;
  final double? price;
  final int quantity;

  Map<String, dynamic> toJson() {
    if (itemId != null) {
      return {'itemId': itemId, 'quantity': quantity};
    }
    return {'name': name, 'price': price, 'quantity': quantity};
  }
}

class CreateOrderRequest {
  const CreateOrderRequest({
    required this.customerName,
    required this.items,
  });

  final String customerName;
  final List<CreateOrderLinePayload> items;

  Map<String, dynamic> toJson() => {
        'customerName': customerName,
        'items': items.map((line) => line.toJson()).toList(growable: false),
      };
}

class OrderListQuery {
  const OrderListQuery({
    this.page = 0,
    this.size = 10,
    this.createdFrom,
    this.createdTo,
  });

  final int page;
  final int size;
  final String? createdFrom;
  final String? createdTo;
}
