import 'package:flutter_test/flutter_test.dart';
import 'package:frip_app/core/models.dart';

void main() {
  test('Order parses totals and status', () {
    final o = Order.fromJson({
      'id': 1, 'order_number': 'Bp000000000001', 'status': 'pending', 'subtotal': 25, 'tax_rate': 10,
      'tax_amount': 2.5, 'insurance_amount': 5, 'grand_total': 32.5, 'created_at': '2024-06-24T08:00:00Z',
    });
    expect(o.totals.grand, 32.5);
    expect(o.status, 'pending');
  });
}
