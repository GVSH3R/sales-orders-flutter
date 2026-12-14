class Item {
  const Item({
    required this.id,
    required this.name,
    required this.price,
  });

  final int id;
  final String name;
  final double price;

  factory Item.fromJson(Map<String, dynamic> json) {
    return Item(
      id: (json['id'] as num).toInt(),
      name: (json['name'] as String?) ?? '',
      price: (json['price'] as num).toDouble(),
    );
  }
}
