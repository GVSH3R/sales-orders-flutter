import 'package:material_ui/material_ui.dart';

class PaginationBar extends StatelessWidget {
  const PaginationBar({
    super.key,
    required this.page,
    required this.totalPages,
    required this.onPageChanged,
    this.disabled = false,
  });

  final int page;
  final int totalPages;
  final bool disabled;
  final ValueChanged<int> onPageChanged;

  @override
  Widget build(BuildContext context) {
    final safeTotal = totalPages < 1 ? 1 : totalPages;
    final canGoPrev = page > 0 && !disabled;
    final canGoNext = page + 1 < totalPages && !disabled;

    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          OutlinedButton.icon(
            onPressed: canGoPrev ? () => onPageChanged(page - 1) : null,
            icon: const Icon(Icons.chevron_left, size: 18),
            label: const Text('Previous'),
          ),
          Text(
            'Page ${page + 1} of $safeTotal',
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: const Color(0xFF64748B),
                ),
          ),
          OutlinedButton.icon(
            onPressed: canGoNext ? () => onPageChanged(page + 1) : null,
            iconAlignment: IconAlignment.end,
            icon: const Icon(Icons.chevron_right, size: 18),
            label: const Text('Next'),
          ),
        ],
      ),
    );
  }
}
