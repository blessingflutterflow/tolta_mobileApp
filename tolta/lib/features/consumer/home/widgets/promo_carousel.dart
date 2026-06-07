import 'dart:async';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/constants/app_constants.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../data/mock_home_data.dart';

// ─── Firestore banners provider ───────────────────────────────────────────────

final bannersProvider = StreamProvider<List<Map<String, dynamic>>>((ref) {
  return FirebaseFirestore.instance
      .collection('banners')
      .where('isActive', isEqualTo: true)
      .orderBy('order')
      .snapshots()
      .map((s) => s.docs.map((d) => {'id': d.id, ...d.data()}).toList());
});

// ─── Carousel ─────────────────────────────────────────────────────────────────

class PromoCarousel extends ConsumerStatefulWidget {
  const PromoCarousel({super.key});

  @override
  ConsumerState<PromoCarousel> createState() => _PromoCarouselState();
}

class _PromoCarouselState extends ConsumerState<PromoCarousel> {
  final _controller = PageController();
  int _current = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _startTimer(3);
  }

  void _startTimer(int count) {
    _timer?.cancel();
    if (count < 2) return;
    _timer = Timer.periodic(const Duration(seconds: 4), (_) {
      if (!mounted) return;
      final next = (_current + 1) % count;
      _controller.animateToPage(
        next,
        duration: const Duration(milliseconds: 500),
        curve: Curves.easeInOut,
      );
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _handleAction(Map<String, dynamic> banner, BuildContext context) {
    final action = banner['action'] as Map<String, dynamic>? ?? {};
    final type   = action['type'] as String? ?? 'none';
    final value  = action['value'] as String? ?? '';

    switch (type) {
      case 'vendor':
        if (value.isNotEmpty) context.push(AppRoutes.storeProfilePath(value));
        break;
      case 'url':
        // Could use url_launcher here
        break;
      case 'category':
        // Could switch category on home screen
        break;
      default:
        break;
    }
  }

  @override
  Widget build(BuildContext context) {
    final bannersAsync = ref.watch(bannersProvider);
    final banners = bannersAsync.valueOrNull;

    // Use Firestore banners if available, fallback to mock
    final items = (banners != null && banners.isNotEmpty) ? banners : null;

    if (items != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _startTimer(items.length));
    }

    return Column(
      children: [
        SizedBox(
          height: 150,
          child: items != null
              ? PageView.builder(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _current = i),
                  itemCount: items.length,
                  itemBuilder: (context, i) => GestureDetector(
                    onTap: () => _handleAction(items[i], context),
                    child: _FirestoreBanner(banner: items[i]),
                  ),
                )
              : PageView.builder(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _current = i),
                  itemCount: MockHomeData.promoBanners.length,
                  itemBuilder: (context, i) => _MockBanner(banner: MockHomeData.promoBanners[i]),
                ),
        ),
        const SizedBox(height: AppSpacing.md),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: List.generate(
            items?.length ?? MockHomeData.promoBanners.length,
            (i) {
              final active = i == _current;
              return AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: active ? 20 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: active ? AppColors.dark : AppColors.divider,
                  borderRadius: AppRadius.pillBr,
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

// ─── Firestore banner card ────────────────────────────────────────────────────

class _FirestoreBanner extends StatelessWidget {
  final Map<String, dynamic> banner;
  const _FirestoreBanner({required this.banner});

  @override
  Widget build(BuildContext context) {
    final bgColor   = _parseColor(banner['bgColor'] as String?, AppColors.dark);
    final textColor = _parseColor(banner['textColor'] as String?, AppColors.white);
    final isDark    = bgColor.computeLuminance() < 0.3;
    final accent    = isDark ? AppColors.primary : AppColors.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Container(
        decoration: BoxDecoration(color: bgColor, borderRadius: AppRadius.lgBr, boxShadow: AppShadows.md),
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  if ((banner['eyebrow'] as String?)?.isNotEmpty == true)
                    Text(banner['eyebrow'] as String, style: AppTypography.eyebrow.copyWith(color: accent)),
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    banner['title'] as String? ?? '',
                    style: AppTypography.headingMedium.copyWith(color: textColor, height: 1.2),
                  ),
                  if ((banner['cta'] as String?)?.isNotEmpty == true) ...[
                    const SizedBox(height: AppSpacing.md),
                    Row(
                      children: [
                        Text(banner['cta'] as String, style: AppTypography.labelMedium.copyWith(color: accent)),
                        const SizedBox(width: 4),
                        Icon(PhosphorIcons.arrowRight(PhosphorIconsStyle.bold), size: 13, color: accent),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(PhosphorIcons.tag(PhosphorIconsStyle.fill), size: 28, color: accent.withValues(alpha: 0.6)),
            ),
          ],
        ),
      ),
    );
  }

  Color _parseColor(String? hex, Color fallback) {
    if (hex == null || hex.isEmpty) return fallback;
    try {
      final clean = hex.replaceAll('#', '');
      return Color(int.parse('FF$clean', radix: 16));
    } catch (_) {
      return fallback;
    }
  }
}

// ─── Mock banner card (fallback) ──────────────────────────────────────────────

class _MockBanner extends StatelessWidget {
  final MockPromoBanner banner;
  const _MockBanner({required this.banner});

  @override
  Widget build(BuildContext context) {
    final isDark  = banner.bgColor == AppColors.dark || banner.bgColor.computeLuminance() < 0.3;
    final accent  = isDark ? AppColors.primary : AppColors.dark;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl),
      child: Container(
        decoration: BoxDecoration(color: banner.bgColor, borderRadius: AppRadius.lgBr, boxShadow: AppShadows.md),
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(banner.eyebrow, style: AppTypography.eyebrow.copyWith(color: accent)),
                  const SizedBox(height: AppSpacing.sm),
                  Text(banner.title, style: AppTypography.headingMedium.copyWith(color: banner.textColor, height: 1.2)),
                  const SizedBox(height: AppSpacing.md),
                  Row(
                    children: [
                      Text(banner.cta, style: AppTypography.labelMedium.copyWith(color: accent)),
                      const SizedBox(width: 4),
                      Icon(PhosphorIcons.arrowRight(PhosphorIconsStyle.bold), size: 13, color: accent),
                    ],
                  ),
                ],
              ),
            ),
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(color: accent.withValues(alpha: 0.12), shape: BoxShape.circle),
              child: Icon(PhosphorIcons.tag(PhosphorIconsStyle.fill), size: 28, color: accent.withValues(alpha: 0.6)),
            ),
          ],
        ),
      ),
    );
  }
}
