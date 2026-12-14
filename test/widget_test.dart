import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sales_orders_flutter/core/token_storage.dart';
import 'package:sales_orders_flutter/main.dart';

void main() {
  testWidgets('SalesOrdersApp redirects unauthenticated users to Sign in', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [tokenStorageProvider.overrideWithValue(InMemoryTokenStorage())],
        child: const SalesOrdersApp(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sign in'), findsWidgets);
    expect(find.text('Username'), findsOneWidget);
  });
}
