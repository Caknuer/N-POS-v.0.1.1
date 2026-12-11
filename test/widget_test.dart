import 'package:flutter_test/flutter_test.dart';

import 'package:n_pos/app_state.dart';
import 'package:n_pos/models.dart';

void main() {
  test('cart calculates subtotal and item count', () {
    final state = AppState();
    final product = Product(
      id: 'p1',
      name: 'Beras 5 kg',
      category: 'Sembako',
      baseUnit: 'karung',
      cost: 60000,
      price: 76000,
      stock: 12,
      minStock: 3,
    );
    state.addToCart(product);
    state.addToCart(product);
    expect(state.itemCount, 2);
    expect(state.subtotal, 152000);
    expect(state.total, 152000);
  });
}
