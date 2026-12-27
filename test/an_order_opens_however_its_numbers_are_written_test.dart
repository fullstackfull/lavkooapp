import 'package:flutter_test/flutter_test.dart';
import 'package:syriapharmacy/features/product/domain/models/product_model.dart';

/// An order keeps its product as it stood on the day, and the days did not all write a price the same way: 82.5 and "82.50" are one price.
void main() {
  for (final (String how, Object price, Object discount) in [
    ('numbers', 82.5, 10),
    ('text', '82.50', '10'),
  ]) {
    test('a product whose prices are kept as $how is read', () {
      final product = Product.fromJson({
        'id': 1,
        'name': 'A cream',
        'unit_price': price,
        'purchase_price': price,
        'discount': discount,
        'tax': '0',
        'variation': [
          {'type': '50ml', 'price': price, 'sku': 'A-1', 'qty': 2}
        ],
      });

      expect(product.unitPrice, 82.5);
      expect(product.discount, 10);
      expect(product.variation!.single.price, 82.5);
    });
  }
}
