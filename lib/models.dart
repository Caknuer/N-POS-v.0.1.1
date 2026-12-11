class Product {
  Product({
    required this.id,
    required this.name,
    required this.category,
    required this.baseUnit,
    required this.cost,
    required this.price,
    required this.stock,
    required this.minStock,
  });

  final String id;
  final String name;
  final String category;
  final String baseUnit;
  final int cost;
  final int price;
  int stock;
  final int minStock;
}

class CartItem {
  CartItem({required this.product, this.qty = 1});

  final Product product;
  int qty;
}

class SaleRecord {
  SaleRecord({
    required this.id,
    required this.number,
    required this.total,
    required this.subtotal,
    required this.tax,
    required this.cost,
    required this.createdAt,
    required this.items,
  });

  final String id;
  final String number;
  final int total;
  final int subtotal;
  final int tax;
  final int cost;
  final DateTime createdAt;
  final List<CartItem> items;
  bool voided = false;
}
