import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'core/auth_service.dart';
import 'features/items/item_list_screen.dart';
import 'features/login/login_screen.dart';
import 'features/orders/order_detail_screen.dart';
import 'features/orders/order_list_screen.dart';
import 'features/orders/order_request_mapper.dart';
import 'shared/app_shell.dart';

class _RouterRefreshNotifier extends ChangeNotifier {
  void trigger() => notifyListeners();
}

final appRouterProvider = Provider<GoRouter>((ref) {
  final refreshNotifier = _RouterRefreshNotifier();
  ref.onDispose(refreshNotifier.dispose);

  ref.listen<AuthState>(authProvider, (_, _) => refreshNotifier.trigger());

  return GoRouter(
    initialLocation: '/orders',
    refreshListenable: refreshNotifier,
    redirect: (context, state) {
      final auth = ref.read(authProvider);
      if (!auth.initialized) {
        return null;
      }
      final loggingIn = state.matchedLocation == '/login';
      if (!auth.isLoggedIn && !loggingIn) {
        return '/login';
      }
      if (auth.isLoggedIn && loggingIn) {
        return '/orders';
      }
      return null;
    },
    errorBuilder: (context, state) => Scaffold(
      appBar: AppBar(
        title: const Text('Sales Orders', style: TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Page not found',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 8),
              Text(
                state.uri.toString(),
                style: const TextStyle(color: Color(0xFF64748B)),
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: () => context.go('/orders'),
                child: const Text('Back to Orders'),
              ),
            ],
          ),
        ),
      ),
    ),
    routes: [
      GoRoute(
        path: '/login',
        builder: (context, state) => const LoginScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) => AppShell(
          location: state.uri.path,
          child: child,
        ),
        routes: [
          GoRoute(
            path: '/orders',
            builder: (context, state) => OrderListScreen(
              page: parsePageParam(state.uri.queryParameters['page']),
              createdFrom: state.uri.queryParameters['createdFrom'],
              createdTo: state.uri.queryParameters['createdTo'],
            ),
          ),
          GoRoute(
            path: '/orders/:id',
            builder: (context, state) {
              final extra = state.extra;
              final justCreated = extra is Map && extra['created'] == true;
              return OrderDetailScreen(
                rawId: state.pathParameters['id'] ?? '',
                justCreated: justCreated,
              );
            },
          ),
          GoRoute(
            path: '/items',
            builder: (context, state) => ItemListScreen(
              page: parsePageParam(state.uri.queryParameters['page']),
            ),
          ),
        ],
      ),
    ],
  );
});
