import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/api_error.dart';
import '../../core/idempotency.dart';
import '../../core/validators.dart';
import '../../shared/app_banner.dart';
import '../../shared/currency_format.dart';
import '../items/item_models.dart';
import '../items/items_repository.dart';
import 'order_models.dart';
import 'order_request_mapper.dart';
import 'orders_repository.dart';

const _catalogPageSize = 100;

class _EditableLine {
  _EditableLine()
      : nameController = TextEditingController(),
        priceController = TextEditingController(text: '0'),
        quantityController = TextEditingController(text: '1');

  LineSource source = LineSource.catalog;
  int? itemId;
  final TextEditingController nameController;
  final TextEditingController priceController;
  final TextEditingController quantityController;

  OrderLineDraft toDraft() => OrderLineDraft(
        source: source,
        itemId: itemId,
        name: nameController.text,
        price: parseNonNegativePrice(priceController.text),
        quantity: parsePositiveInteger(quantityController.text),
      );

  void dispose() {
    nameController.dispose();
    priceController.dispose();
    quantityController.dispose();
  }
}

class OrderCreateForm extends ConsumerStatefulWidget {
  const OrderCreateForm({super.key, required this.onCreated});

  final ValueChanged<Order> onCreated;

  @override
  ConsumerState<OrderCreateForm> createState() => _OrderCreateFormState();
}

class _OrderCreateFormState extends ConsumerState<OrderCreateForm> {
  final _customerController = TextEditingController();
  final List<_EditableLine> _lines = [_EditableLine()];

  List<Item> _catalog = const [];
  bool _catalogTruncated = false;
  String? _catalogError;
  bool _submitting = false;
  bool _submitted = false;
  String? _error;

  // Reused on retries after a network failure so the server returns the same order
  // instead of a duplicate. Cleared whenever the form payload changes.
  String? _pendingIdempotencyKey;

  @override
  void initState() {
    super.initState();
    _customerController.addListener(_invalidateKey);
    _attachLineListeners(_lines.first);
    unawaited(_loadCatalog());
  }

  @override
  void dispose() {
    _customerController.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  void _invalidateKey() {
    _pendingIdempotencyKey = null;
  }

  void _attachLineListeners(_EditableLine line) {
    line.nameController.addListener(_invalidateKey);
    line.priceController.addListener(_invalidateKey);
    line.quantityController.addListener(_invalidateKey);
  }

  Future<void> _loadCatalog() async {
    try {
      final page = await ref.read(itemsRepositoryProvider).list(page: 0, size: _catalogPageSize);
      if (!mounted) {
        return;
      }
      setState(() {
        _catalog = page.content;
        _catalogTruncated = page.totalElements > page.content.length;
        _catalogError = null;
      });
    } catch (err) {
      if (mounted) {
        setState(() => _catalogError = 'Could not load catalog: ${describeApiError(err)}');
      }
    }
  }

  void _addLine() {
    final line = _EditableLine();
    _attachLineListeners(line);
    setState(() {
      _lines.add(line);
      _pendingIdempotencyKey = null;
    });
  }

  void _removeLine(int index) {
    if (_lines.length <= 1) {
      return;
    }
    setState(() {
      final removed = _lines.removeAt(index);
      removed.dispose();
      _pendingIdempotencyKey = null;
    });
  }

  Future<void> _submit() async {
    if (_submitting) {
      return;
    }

    final customerError = validateNotBlank(
      _customerController.text,
      fieldName: 'Customer name',
      maxLength: 200,
    );
    final drafts = _lines.map((line) => line.toDraft()).toList(growable: false);

    setState(() {
      _submitted = true;
      _error = null;
    });

    if (customerError != null || hasInvalidLines(drafts)) {
      setState(() => _error = customerError ?? 'Fix the highlighted fields before submitting.');
      return;
    }

    _pendingIdempotencyKey ??= createIdempotencyKey();
    setState(() => _submitting = true);

    try {
      final request = toCreateOrderRequest(
        customerName: _customerController.text,
        lines: drafts,
      );
      final order = await ref.read(ordersRepositoryProvider).create(
            request,
            idempotencyKey: _pendingIdempotencyKey!,
          );
      if (!mounted) {
        return;
      }
      _pendingIdempotencyKey = null;
      _resetForm();
      widget.onCreated(order);
    } catch (err) {
      if (mounted) {
        setState(() => _error = describeApiError(err));
      }
    } finally {
      if (mounted) {
        setState(() => _submitting = false);
      }
    }
  }

  void _resetForm() {
    _customerController.clear();
    for (final line in _lines) {
      line.dispose();
    }
    final fresh = _EditableLine();
    _attachLineListeners(fresh);
    setState(() {
      _lines
        ..clear()
        ..add(fresh);
      _submitted = false;
      _error = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final customerError = _submitted
        ? validateNotBlank(_customerController.text, fieldName: 'Customer name', maxLength: 200)
        : null;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'New order',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 12),
            AppBanner(message: _error, variant: BannerVariant.error),
            if (_catalogError != null)
              AppBanner(message: _catalogError, variant: BannerVariant.warning)
            else if (_catalogTruncated)
              const AppBanner(
                message: 'Showing the first 100 catalog items. Use a manual item if yours is not listed.',
                variant: BannerVariant.warning,
              ),
            TextField(
              controller: _customerController,
              decoration: InputDecoration(
                labelText: 'Customer name',
                hintText: 'Ana Lopez',
                errorText: customerError,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Items',
                  style: Theme.of(context).textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700),
                ),
                OutlinedButton.icon(
                  onPressed: _addLine,
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('Add line'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            for (var i = 0; i < _lines.length; i++) _buildLineCard(context, i),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _submitting ? null : _submit,
              child: Text(_submitting ? 'Creating order...' : 'Create order'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLineCard(BuildContext context, int index) {
    final line = _lines[index];
    final lineErr = _submitted ? getLineError(line.toDraft()) : null;

    return Container(
      key: ObjectKey(line),
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: lineErr != null ? const Color(0xFFEF4444) : const Color(0xFFE2E8F0),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 10,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              SizedBox(
                width: 175,
                child: DropdownButtonFormField<LineSource>(
                  initialValue: line.source,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Source'),
                  items: const [
                    DropdownMenuItem(value: LineSource.catalog, child: Text('From catalog')),
                    DropdownMenuItem(value: LineSource.manual, child: Text('Manual item')),
                  ],
                  onChanged: (value) {
                    if (value == null) return;
                    setState(() {
                      line.source = value;
                      _pendingIdempotencyKey = null;
                    });
                  },
                ),
              ),
              if (line.source == LineSource.catalog)
                SizedBox(
                  width: 260,
                  child: DropdownButtonFormField<int>(
                    initialValue: _catalog.any((item) => item.id == line.itemId) ? line.itemId : null,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Catalog item'),
                    hint: const Text('Choose an item'),
                    items: _catalog
                        .map(
                          (item) => DropdownMenuItem<int>(
                            value: item.id,
                            child: Text(
                              '${item.name} (${formatMxn(item.price)})',
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        )
                        .toList(growable: false),
                    onChanged: (value) {
                      setState(() {
                        line.itemId = value;
                        _pendingIdempotencyKey = null;
                      });
                    },
                  ),
                )
              else ...[
                SizedBox(
                  width: 200,
                  child: TextField(
                    controller: line.nameController,
                    decoration: const InputDecoration(
                      labelText: 'Name',
                      hintText: 'Custom service',
                    ),
                  ),
                ),
                SizedBox(
                  width: 120,
                  child: TextField(
                    controller: line.priceController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(labelText: 'Price'),
                  ),
                ),
              ],
              SizedBox(
                width: 95,
                child: TextField(
                  controller: line.quantityController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'Qty'),
                ),
              ),
              IconButton(
                tooltip: 'Remove line',
                onPressed: _lines.length > 1 ? () => _removeLine(index) : null,
                icon: const Icon(Icons.delete_outline),
              ),
            ],
          ),
          if (lineErr != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                lineErr,
                style: const TextStyle(color: Color(0xFFB91C1C), fontSize: 12.5),
              ),
            ),
        ],
      ),
    );
  }
}
