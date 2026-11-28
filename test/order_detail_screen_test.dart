import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:yanaworldwide_store/screens/order_detail_screen.dart';

void main() {
  testWidgets('shows saved order quantities, coupon, taxes and total on a narrow screen', (tester) async {
    tester.view.physicalSize = const Size(360, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    await tester.pumpWidget(MaterialApp(home: OrderDetailScreen(order: {
      'number': '42', 'currency': 'INR', 'status': 'processing',
      'date_created': '2026-11-27T10:30:00',
      'line_items': [{
        'name': 'Handlebar', 'quantity': 2, 'subtotal': '1000',
        'total': '900', 'total_tax': '162', 'sku': 'HB-01',
        'meta_data': [{'key': 'Color', 'value': 'Black'}],
      }],
      'discount_total': '100', 'discount_tax': '18',
      'coupon_lines': [{'code': 'SAVE10', 'discount': '100'}],
      'shipping_total': '50', 'total_tax': '171', 'total': '1121',
      'payment_method_title': 'Cash on delivery',
      'billing': {'first_name': 'Test', 'city': 'Delhi'},
    })));
    expect(find.text('Order #42'), findsOneWidget);
    expect(find.text('Quantity: 2'), findsOneWidget);
    expect(find.text('Color: Black'), findsOneWidget);
    expect(find.text('₹500.00'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Coupon: SAVE10'), 250);
    expect(find.text('₹100.00 off (excl. tax)'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Order total'), 200);
    expect(find.text('₹1121.00'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('Billing details'), 200);
    expect(tester.takeException(), isNull);
  });

  testWidgets('missing legacy order fields do not crash', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: OrderDetailScreen(order: {})));
    expect(find.text('Product details are not available.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
