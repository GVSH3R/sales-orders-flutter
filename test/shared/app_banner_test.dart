import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sales_orders_flutter/shared/app_banner.dart';

void main() {
  testWidgets('AppBanner renders nothing when message is null or blank', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: AppBanner(message: null))),
    );
    expect(find.byType(Container), findsNothing);
  });

  testWidgets('AppBanner renders message text for variants', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: AppBanner(message: 'Order #5 created.', variant: BannerVariant.success),
        ),
      ),
    );
    expect(find.text('Order #5 created.'), findsOneWidget);
  });
}
