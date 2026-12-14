import 'package:material_ui/material_ui.dart';

enum BannerVariant { error, warning, success }

class AppBanner extends StatelessWidget {
  const AppBanner({
    super.key,
    required this.message,
    this.variant = BannerVariant.error,
  });

  final String? message;
  final BannerVariant variant;

  @override
  Widget build(BuildContext context) {
    final text = message?.trim() ?? '';
    if (text.isEmpty) {
      return const SizedBox.shrink();
    }

    final (bg, fg, border, icon) = switch (variant) {
      BannerVariant.error => (
          const Color(0xFFFEF2F2),
          const Color(0xFFB91C1C),
          const Color(0xFFFECACA),
          Icons.error_outline,
        ),
      BannerVariant.warning => (
          const Color(0xFFFFFBEB),
          const Color(0xFF92400E),
          const Color(0xFFFDE68A),
          Icons.warning_amber_rounded,
        ),
      BannerVariant.success => (
          const Color(0xFFECFDF5),
          const Color(0xFF047857),
          const Color(0xFFA7F3D0),
          Icons.check_circle_outline,
        ),
    };

    return Semantics(
      liveRegion: true,
      child: Container(
        width: double.infinity,
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: border),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: fg),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                text,
                style: TextStyle(color: fg, fontSize: 13.5, fontWeight: FontWeight.w500),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
