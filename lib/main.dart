import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'app_router.dart';
import 'core/auth_service.dart';
import 'shared/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const ProviderScope(child: SalesOrdersApp()));
}

class SalesOrdersApp extends ConsumerStatefulWidget {
  const SalesOrdersApp({super.key});

  @override
  ConsumerState<SalesOrdersApp> createState() => _SalesOrdersAppState();
}

class _SalesOrdersAppState extends ConsumerState<SalesOrdersApp> {
  @override
  void initState() {
    super.initState();
    unawaited(Future.microtask(() => ref.read(authProvider.notifier).restoreSession()));
  }

  @override
  Widget build(BuildContext context) {
    final auth = ref.watch(authProvider);
    final router = ref.watch(appRouterProvider);

    if (!auth.initialized) {
      return MaterialApp(
        title: 'Sales Orders',
        theme: AppTheme.light(),
        home: const Scaffold(
          body: Center(child: CircularProgressIndicator()),
        ),
      );
    }

    return MaterialApp.router(
      title: 'Sales Orders',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      routerConfig: router,
    );
  }
}
