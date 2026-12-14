import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import '../../core/api_error.dart';
import '../../core/models.dart';
import '../../shared/app_banner.dart';
import '../../shared/currency_format.dart';
import '../../shared/order_status_badge.dart';
import '../../shared/pagination_bar.dart';
import 'order_create_form.dart';
import 'order_models.dart';
import 'order_request_mapper.dart';
import 'orders_repository.dart';

const _pageSize = 10;
final _isoFormatter = DateFormat('yyyy-MM-dd');

class OrderListScreen extends ConsumerStatefulWidget {
  const OrderListScreen({
    super.key,
    required this.page,
    this.createdFrom,
    this.createdTo,
  });

  final int page;
  final String? createdFrom;
  final String? createdTo;

  @override
  ConsumerState<OrderListScreen> createState() => _OrderListScreenState();
}

class _OrderListScreenState extends ConsumerState<OrderListScreen> {
  PageResponse<Order>? _result;
  bool _loading = true;
  String? _error;
  String? _draftFrom;
  String? _draftTo;
  int _loadSeq = 0;

  @override
  void initState() {
    super.initState();
    _syncDraftFilters();
    unawaited(_loadOrders());
  }

  @override
  void didUpdateWidget(covariant OrderListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page ||
        oldWidget.createdFrom != widget.createdFrom ||
        oldWidget.createdTo != widget.createdTo) {
      _syncDraftFilters();
      unawaited(_loadOrders());
    }
  }

  String? get _committedFrom => isIsoDate(widget.createdFrom) ? widget.createdFrom : null;
  String? get _committedTo => isIsoDate(widget.createdTo) ? widget.createdTo : null;

  void _syncDraftFilters() {
    _draftFrom = _committedFrom;
    _draftTo = _committedTo;
  }

  Future<void> _loadOrders() async {
    final requestId = ++_loadSeq;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final page = await ref.read(ordersRepositoryProvider).list(
            OrderListQuery(
              page: widget.page,
              size: _pageSize,
              createdFrom: _committedFrom,
              createdTo: _committedTo,
            ),
          );
      if (!mounted || requestId != _loadSeq) {
        return;
      }
      setState(() {
        _result = page;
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

  void _navigate({required int page, String? from, String? to}) {
    final params = <String, String>{};
    if (page > 0) params['page'] = '$page';
    if (from != null && from.isNotEmpty) params['createdFrom'] = from;
    if (to != null && to.isNotEmpty) params['createdTo'] = to;
    final uri = Uri(path: '/orders', queryParameters: params.isEmpty ? null : params);
    context.go(uri.toString());
  }

  Future<void> _pickDate({required bool isFrom}) async {
    final current = isFrom ? _draftFrom : _draftTo;
    final initial = current != null && isIsoDate(current)
        ? DateTime.parse(current)
        : DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      final formatted = _isoFormatter.format(picked);
      if (isFrom) {
        _draftFrom = formatted;
      } else {
        _draftTo = formatted;
      }
    });
  }

  void _applyFilters() {
    if (_draftFrom != null && _draftTo != null && _draftFrom!.compareTo(_draftTo!) > 0) {
      setState(() => _error = "The 'from' date cannot be after the 'to' date.");
      return;
    }
    _navigate(page: 0, from: _draftFrom, to: _draftTo);
  }

  void _clearFilters() {
    setState(() {
      _draftFrom = null;
      _draftTo = null;
      _error = null;
    });
    _navigate(page: 0);
  }

  @override
  Widget build(BuildContext context) {
    final pageData = _result;

    return RefreshIndicator(
      onRefresh: _loadOrders,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Sales orders',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Prices are copied into each order when it is created.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: const Color(0xFF64748B)),
          ),
          const SizedBox(height: 16),
          OrderCreateForm(
            onCreated: (order) => context.go('/orders/${order.id}', extra: {'created': true}),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Orders',
                        style: Theme.of(context)
                            .textTheme
                            .titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      if (pageData != null)
                        Text(
                          '${pageData.totalElements} total',
                          style: const TextStyle(color: Color(0xFF64748B)),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  AppBanner(message: _error, variant: BannerVariant.error),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      OutlinedButton.icon(
                        onPressed: () => _pickDate(isFrom: true),
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(_draftFrom == null ? 'From date' : 'From: $_draftFrom'),
                      ),
                      OutlinedButton.icon(
                        onPressed: () => _pickDate(isFrom: false),
                        icon: const Icon(Icons.calendar_today, size: 16),
                        label: Text(_draftTo == null ? 'To date' : 'To: $_draftTo'),
                      ),
                      FilledButton(
                        onPressed: _applyFilters,
                        child: const Text('Filter'),
                      ),
                      OutlinedButton(
                        onPressed: _clearFilters,
                        child: const Text('Clear'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (_loading && pageData == null)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: CircularProgressIndicator(),
                      ),
                    )
                  else if (pageData == null || pageData.content.isEmpty)
                    const Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'No orders match these filters.',
                          style: TextStyle(color: Color(0xFF64748B)),
                        ),
                      ),
                    )
                  else ...[
                    Opacity(
                      opacity: _loading ? 0.5 : 1,
                      child: Column(
                        children: [
                          for (final order in pageData.content)
                            Column(
                              children: [
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  onTap: () => context.go('/orders/${order.id}'),
                                  title: Text(
                                    '#${order.id} · ${order.customerName}',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      color: order.isCancelled
                                          ? const Color(0xFF64748B)
                                          : const Color(0xFF0F172A),
                                    ),
                                  ),
                                  subtitle: Text(
                                    '${order.createdAt} · ${order.items.length} item${order.items.length == 1 ? '' : 's'} · ${formatMxn(order.total)}',
                                  ),
                                  trailing: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      OrderStatusBadge(isCancelled: order.isCancelled),
                                      const SizedBox(width: 8),
                                      const Icon(Icons.chevron_right, color: Color(0xFF64748B)),
                                    ],
                                  ),
                                ),
                                const Divider(height: 1),
                              ],
                            ),
                        ],
                      ),
                    ),
                    PaginationBar(
                      page: pageData.page,
                      totalPages: pageData.totalPages,
                      disabled: _loading,
                      onPageChanged: (nextPage) =>
                          _navigate(page: nextPage, from: _committedFrom, to: _committedTo),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
