import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/api_error.dart';
import '../../core/models.dart';
import '../../core/validators.dart';
import '../../shared/app_banner.dart';
import '../../shared/currency_format.dart';
import '../../shared/pagination_bar.dart';
import 'item_models.dart';
import 'items_repository.dart';

const _pageSize = 10;

class ItemListScreen extends ConsumerStatefulWidget {
  const ItemListScreen({super.key, required this.page});

  final int page;

  @override
  ConsumerState<ItemListScreen> createState() => _ItemListScreenState();
}

class _ItemListScreenState extends ConsumerState<ItemListScreen> {
  final _createFormKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _priceController = TextEditingController(text: '0');
  final _editPriceController = TextEditingController();

  PageResponse<Item>? _result;
  bool _loading = true;
  bool _saving = false;
  int? _editingId;
  String? _error;
  String? _notice;
  int _loadSeq = 0;

  @override
  void initState() {
    super.initState();
    unawaited(_loadPage(widget.page));
  }

  @override
  void didUpdateWidget(covariant ItemListScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.page != widget.page) {
      unawaited(_loadPage(widget.page));
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _editPriceController.dispose();
    super.dispose();
  }

  Future<void> _loadPage(int page) async {
    final requestId = ++_loadSeq;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final data = await ref.read(itemsRepositoryProvider).list(page: page, size: _pageSize);
      if (!mounted || requestId != _loadSeq) {
        return;
      }
      setState(() {
        _result = data;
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

  void _goToPage(int page) {
    if (page <= 0) {
      context.go('/items');
    } else {
      context.go('/items?page=$page');
    }
  }

  Future<void> _createItem() async {
    if (_saving) {
      return;
    }
    if (!(_createFormKey.currentState?.validate() ?? false)) {
      return;
    }

    final price = parseNonNegativePrice(_priceController.text);
    if (price == null) {
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
      _notice = null;
    });

    try {
      final created = await ref.read(itemsRepositoryProvider).create(
            name: _nameController.text.trim(),
            price: price,
          );
      if (!mounted) {
        return;
      }
      _nameController.clear();
      _priceController.text = '0';
      setState(() => _notice = 'Created "${created.name}".');
      await _loadPage(widget.page);
    } catch (err) {
      if (mounted) {
        setState(() => _error = describeApiError(err));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  void _startEdit(Item item) {
    setState(() {
      _editingId = item.id;
      _editPriceController.text = item.price.toStringAsFixed(2);
      _error = null;
    });
  }

  Future<void> _savePrice(Item item) async {
    if (_saving) {
      return;
    }
    final price = parseNonNegativePrice(_editPriceController.text);
    if (price == null) {
      setState(() => _error = 'Enter a valid price (0 or higher).');
      return;
    }

    setState(() {
      _saving = true;
      _error = null;
      _notice = null;
    });

    try {
      final updated = await ref.read(itemsRepositoryProvider).updatePrice(
            id: item.id,
            price: price,
          );
      if (!mounted) {
        return;
      }
      setState(() {
        _editingId = null;
        _notice = '"${updated.name}" now costs ${formatMxn(updated.price)}.';
      });
      await _loadPage(widget.page);
    } catch (err) {
      if (mounted) {
        setState(() => _error = describeApiError(err));
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final pageData = _result;

    return RefreshIndicator(
      onRefresh: () => _loadPage(widget.page),
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Catalog',
            style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Items that orders can reference. Price changes never alter past orders.',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: const Color(0xFF64748B)),
          ),
          const SizedBox(height: 16),
          AppBanner(message: _notice, variant: BannerVariant.success),
          AppBanner(message: _error, variant: BannerVariant.error),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _createFormKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Add an item',
                      style: Theme.of(context)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      crossAxisAlignment: WrapCrossAlignment.start,
                      children: [
                        SizedBox(
                          width: 280,
                          child: TextFormField(
                            controller: _nameController,
                            decoration: const InputDecoration(
                              labelText: 'Name',
                              hintText: 'Wireless headphones',
                            ),
                            validator: (v) =>
                                validateNotBlank(v, fieldName: 'Name', maxLength: 200),
                          ),
                        ),
                        SizedBox(
                          width: 150,
                          child: TextFormField(
                            controller: _priceController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(labelText: 'Price (MXN)'),
                            validator: validateNonNegativePrice,
                          ),
                        ),
                        FilledButton(
                          onPressed: _saving ? null : _createItem,
                          child: Text(_saving ? 'Saving...' : 'Add item'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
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
                        'Items',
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
                          'No items yet. Add the first one above.',
                          style: TextStyle(color: Color(0xFF64748B)),
                        ),
                      ),
                    )
                  else ...[
                    Opacity(
                      opacity: _loading ? 0.5 : 1,
                      child: Column(
                        children: [
                          for (final item in pageData.content)
                            Column(
                              children: [
                                ListTile(
                                  contentPadding: EdgeInsets.zero,
                                  title: Text(
                                    '#${item.id} · ${item.name}',
                                    style: const TextStyle(fontWeight: FontWeight.w600),
                                  ),
                                  subtitle: _editingId == item.id
                                      ? Padding(
                                          padding: const EdgeInsets.only(top: 8),
                                          child: Wrap(
                                            spacing: 8,
                                            runSpacing: 8,
                                            crossAxisAlignment: WrapCrossAlignment.center,
                                            children: [
                                              SizedBox(
                                                width: 140,
                                                child: TextField(
                                                  controller: _editPriceController,
                                                  keyboardType:
                                                      const TextInputType.numberWithOptions(
                                                    decimal: true,
                                                  ),
                                                  decoration: const InputDecoration(
                                                    labelText: 'New price',
                                                  ),
                                                ),
                                              ),
                                              FilledButton(
                                                onPressed: _saving ? null : () => _savePrice(item),
                                                child: const Text('Save'),
                                              ),
                                              OutlinedButton(
                                                onPressed: () => setState(() => _editingId = null),
                                                child: const Text('Cancel'),
                                              ),
                                            ],
                                          ),
                                        )
                                      : Text(formatMxn(item.price)),
                                  trailing: _editingId == item.id
                                      ? null
                                      : OutlinedButton(
                                          onPressed: () => _startEdit(item),
                                          child: const Text('Change price'),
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
                      onPageChanged: _goToPage,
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
