import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api_error.dart';
import '../../shared/app_banner.dart';
import '../../shared/currency_format.dart';
import '../../shared/order_status_badge.dart';
import 'order_models.dart';
import 'order_request_mapper.dart';
import 'orders_repository.dart';

class OrderDetailScreen extends ConsumerStatefulWidget {
  const OrderDetailScreen({
    super.key,
    required this.rawId,
    this.justCreated = false,
  });

  final String rawId;
  final bool justCreated;

  @override
  ConsumerState<OrderDetailScreen> createState() => _OrderDetailScreenState();
}

class _OrderDetailScreenState extends ConsumerState<OrderDetailScreen> {
  Order? _order;
  bool _loading = true;
  bool _confirmingCancel = false;
  bool _cancelling = false;
  String? _error;
  String? _notice;
  int _loadSeq = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadOrder(showCreatedNotice: widget.justCreated));
  }

  @override
  void didUpdateWidget(covariant OrderDetailScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.rawId != widget.rawId) {
      unawaited(_loadOrder(showCreatedNotice: widget.justCreated));
    }
  }

  Future<void> _loadOrder({required bool showCreatedNotice}) async {
    final requestId = ++_loadSeq;
    final parsedId = parseOrderId(widget.rawId);

    setState(() {
      _order = null;
      _loading = true;
      _error = null;
      _notice = null;
      _confirmingCancel = false;
    });

    if (parsedId == null) {
      setState(() {
        _error = 'Invalid order ID.';
        _loading = false;
      });
      return;
    }

    try {
      final order = await ref.read(ordersRepositoryProvider).get(parsedId);
      if (!mounted || requestId != _loadSeq) {
        return;
      }
      setState(() {
        _order = order;
        _notice = showCreatedNotice ? 'Order #${order.id} created.' : null;
        _loading = false;
      });
    } catch (err) {
      if (!mounted || requestId != _loadSeq) {
        return;
      }
      setState(() {
        _error = describeApiError(err);
        _loading = false;
      });
    }
  }

  Future<void> _confirmCancel() async {
    final current = _order;
    if (current == null || _cancelling) {
      return;
    }
    setState(() {
      _cancelling = true;
      _error = null;
      _notice = null;
    });

    try {
      final cancelled = await ref.read(ordersRepositoryProvider).cancel(current.id);
      if (!mounted) {
        return;
      }
      setState(() {
        _order = cancelled;
        _confirmingCancel = false;
        _notice = 'Order #${cancelled.id} cancelled.';
      });
    } catch (err) {
      if (mounted) {
        setState(() => _error = describeApiError(err));
      }
    } finally {
      if (mounted) {
        setState(() => _cancelling = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = _order;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            onPressed: () => context.go('/orders'),
            icon: const Icon(Icons.arrow_back, size: 18),
            label: const Text('Back to Orders'),
          ),
        ),
        const SizedBox(height: 8),
        AppBanner(message: _notice, variant: BannerVariant.success),
        AppBanner(message: _error, variant: BannerVariant.error),
        if (_loading)
          const Center(
            child: Padding(
              padding: EdgeInsets.all(32),
              child: CircularProgressIndicator(),
            ),
          )
        else if (order != null)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Order #${order.id}',
                              style: Theme.of(context)
                                  .textTheme
                                  .headlineSmall
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${order.customerName} · ${order.createdAt}',
                              style: const TextStyle(color: Color(0xFF64748B)),
                            ),
                            if (order.isCancelled && order.cancelledAt != null) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Cancelled on ${order.cancelledAt}',
                                style: const TextStyle(color: Color(0xFF991B1B), fontSize: 12.5),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      OrderStatusBadge(isCancelled: order.isCancelled),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(),
                  for (final line in order.items) ...[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(
                        line.itemId == null ? '${line.name} (manual)' : line.name,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      subtitle: Text('Unit price: ${formatMxn(line.price)}'),
                      trailing: Text(
                        'x${line.quantity}',
                        style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 15),
                      ),
                    ),
                    const Divider(height: 1),
                  ],
                  const SizedBox(height: 16),
                  _TotalRow(label: 'Subtotal', value: formatMxn(order.subtotal)),
                  const SizedBox(height: 4),
                  _TotalRow(label: 'IVA (16%)', value: formatMxn(order.iva)),
                  const Divider(height: 20),
                  _TotalRow(label: 'Total', value: formatMxn(order.total), isGrand: true),
                  if (!order.isCancelled) ...[
                    const SizedBox(height: 20),
                    if (_confirmingCancel)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF2F2),
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFFFECACA)),
                        ),
                        child: Wrap(
                          spacing: 10,
                          runSpacing: 10,
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              'Cancel order #${order.id}? This cannot be undone.',
                              style: const TextStyle(
                                color: Color(0xFF991B1B),
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                FilledButton(
                                  onPressed: _cancelling ? null : _confirmCancel,
                                  style: FilledButton.styleFrom(
                                    backgroundColor: const Color(0xFFB91C1C),
                                  ),
                                  child: Text(_cancelling ? 'Cancelling...' : 'Confirm cancel'),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: _cancelling
                                      ? null
                                      : () => setState(() => _confirmingCancel = false),
                                  child: const Text('Keep order'),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: () => setState(() => _confirmingCancel = true),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFB91C1C),
                          side: const BorderSide(color: Color(0xFFFECACA)),
                        ),
                        icon: const Icon(Icons.cancel_outlined, size: 18),
                        label: const Text('Cancel order'),
                      ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

class _TotalRow extends StatelessWidget {
  const _TotalRow({
    required this.label,
    required this.value,
    this.isGrand = false,
  });

  final String label;
  final String value;
  final bool isGrand;

  @override
  Widget build(BuildContext context) {
    final style = isGrand
        ? Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)
        : Theme.of(context).textTheme.bodyMedium;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value, style: style),
      ],
    );
  }
}
