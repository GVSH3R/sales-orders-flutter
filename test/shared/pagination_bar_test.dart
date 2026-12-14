import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sales_orders_flutter/shared/pagination_bar.dart';

void main() {
  testWidgets('PaginationBar disables Previous on first page and emits next page', (tester) async {
    int? selected;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PaginationBar(
            page: 0,
            totalPages: 3,
            onPageChanged: (p) => selected = p,
          ),
        ),
      ),
    );

    expect(find.text('Page 1 of 3'), findsOneWidget);
    await tester.tap(find.text('Previous'));
    expect(selected, isNull);

    await tester.tap(find.text('Next'));
    expect(selected, 1);
  });
}
