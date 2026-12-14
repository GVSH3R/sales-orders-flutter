import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../core/auth_service.dart';

class AppShell extends ConsumerWidget {
  const AppShell({
    super.key,
    required this.location,
    required this.child,
  });

  final String location;
  final Widget child;

  int get _selectedIndex => location.startsWith('/items') ? 1 : 0;

  void _onSelect(BuildContext context, int index) {
    if (index == 0) {
      context.go('/orders');
    } else {
      context.go('/items');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isWide = MediaQuery.sizeOf(context).width >= 760;

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Sales Orders',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (isWide) ...[
            TextButton(
              onPressed: () => context.go('/orders'),
              style: TextButton.styleFrom(
                foregroundColor: _selectedIndex == 0 ? Colors.white : const Color(0xFFBFDBFE),
              ),
              child: const Text('Orders'),
            ),
            TextButton(
              onPressed: () => context.go('/items'),
              style: TextButton.styleFrom(
                foregroundColor: _selectedIndex == 1 ? Colors.white : const Color(0xFFBFDBFE),
              ),
              child: const Text('Catalog'),
            ),
            const SizedBox(width: 8),
          ],
          Padding(
            padding: const EdgeInsets.only(right: 12),
            child: OutlinedButton.icon(
              onPressed: () async {
                await ref.read(authProvider.notifier).logout();
                if (context.mounted) {
                  context.go('/login');
                }
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Color(0xFF93C5FD)),
              ),
              icon: const Icon(Icons.logout, size: 16),
              label: const Text('Log out'),
            ),
          ),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1080),
          child: child,
        ),
      ),
      bottomNavigationBar: isWide
          ? null
          : NavigationBar(
              selectedIndex: _selectedIndex,
              onDestinationSelected: (i) => _onSelect(context, i),
              destinations: const [
                NavigationDestination(
                  icon: Icon(Icons.receipt_long_outlined),
                  selectedIcon: Icon(Icons.receipt_long),
                  label: 'Orders',
                ),
                NavigationDestination(
                  icon: Icon(Icons.inventory_2_outlined),
                  selectedIcon: Icon(Icons.inventory_2),
                  label: 'Catalog',
                ),
              ],
            ),
    );
  }
}
