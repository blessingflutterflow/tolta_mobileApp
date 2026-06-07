import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../core/theme/app_typography.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static final _slides = [
    _Slide(
      icon: PhosphorIcons.basket(PhosphorIconsStyle.fill),
      bgColor: AppColors.dark,
      circleColor: AppColors.primary,
      iconColor: AppColors.dark,
      eyebrow: 'FOR EVERYONE',
      title: 'Groceries at\nyour door',
      body: 'Order fresh groceries from local traders and get them delivered straight to you.',
    ),
    _Slide(
      icon: PhosphorIcons.storefront(PhosphorIconsStyle.fill),
      bgColor: AppColors.primary,
      circleColor: AppColors.dark,
      iconColor: AppColors.primary,
      eyebrow: 'COMMUNITY FIRST',
      title: 'Support local\ntraders',
      body: 'Every order keeps money in the community and helps township businesses grow.',
    ),
    _Slide(
      icon: PhosphorIcons.truck(PhosphorIconsStyle.fill),
      bgColor: AppColors.dark,
      circleColor: AppColors.primary,
      iconColor: AppColors.dark,
      eyebrow: 'STAY INFORMED',
      title: 'Track in\nreal time',
      body: 'Know exactly when your order arrives — from checkout to your doorstep.',
    ),
  ];

  void _next() {
    if (_page < _slides.length - 1) {
      _controller.nextPage(duration: 350.ms, curve: Curves.easeOutCubic);
    } else {
      context.go(AppRoutes.authPhone);
    }
  }

  void _skip() => context.go(AppRoutes.authPhone);

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slide = _slides[_page];
    return Scaffold(
      backgroundColor: slide.bgColor,
      body: SafeArea(
        child: Column(
          children: [
            // Skip button row
            Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xl,
                vertical: AppSpacing.md,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (_page < _slides.length - 1)
                    GestureDetector(
                      onTap: _skip,
                      child: Text(
                        'Skip',
                        style: AppTypography.labelMedium.copyWith(
                          color: slide.bgColor == AppColors.primary
                              ? AppColors.dark.withValues(alpha: 0.6)
                              : AppColors.muted,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            // Hero area
            Expanded(
              flex: 5,
              child: PageView.builder(
                controller: _controller,
                onPageChanged: (i) => setState(() => _page = i),
                itemCount: _slides.length,
                itemBuilder: (context, i) => _HeroArea(slide: _slides[i]),
              ),
            ),
            // Text + nav area
            Expanded(
              flex: 4,
              child: AnimatedSwitcher(
                duration: 300.ms,
                switchInCurve: Curves.easeOut,
                switchOutCurve: Curves.easeIn,
                child: _TextArea(
                  key: ValueKey(_page),
                  slide: slide,
                  page: _page,
                  total: _slides.length,
                  onNext: _next,
                  isLast: _page == _slides.length - 1,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroArea extends StatelessWidget {
  final _Slide slide;
  const _HeroArea({required this.slide});

  @override
  Widget build(BuildContext context) {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Decorative blobs
        Positioned(
          top: 20,
          right: 30,
          child: _Blob(50, slide.circleColor.withValues(alpha: 0.12)),
        ),
        Positioned(
          bottom: 50,
          left: 20,
          child: _Blob(70, slide.circleColor.withValues(alpha: 0.08)),
        ),
        Positioned(
          top: 80,
          left: 50,
          child: _Blob(24, slide.circleColor.withValues(alpha: 0.18)),
        ),
        Positioned(
          bottom: 90,
          right: 60,
          child: _Blob(16, slide.circleColor.withValues(alpha: 0.22)),
        ),
        // Main icon
        Container(
          width: 128,
          height: 128,
          decoration: BoxDecoration(
            color: slide.circleColor,
            borderRadius: AppRadius.xlBr,
            boxShadow: slide.bgColor == AppColors.primary
                ? AppShadows.md
                : AppShadows.primary,
          ),
          child: Icon(slide.icon, size: 54, color: slide.iconColor),
        )
            .animate()
            .scale(
              begin: const Offset(0.7, 0.7),
              duration: 500.ms,
              curve: Curves.elasticOut,
            )
            .fadeIn(duration: 300.ms),
      ],
    );
  }
}

class _TextArea extends StatelessWidget {
  final _Slide slide;
  final int page;
  final int total;
  final VoidCallback onNext;
  final bool isLast;

  const _TextArea({
    super.key,
    required this.slide,
    required this.page,
    required this.total,
    required this.onNext,
    required this.isLast,
  });

  Color get _textColor =>
      slide.bgColor == AppColors.primary ? AppColors.dark : AppColors.white;

  Color get _mutedColor =>
      slide.bgColor == AppColors.primary
          ? AppColors.dark.withValues(alpha: 0.55)
          : AppColors.muted;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.xxl,
        AppSpacing.xl,
        AppSpacing.lg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            slide.eyebrow,
            style: AppTypography.eyebrow.copyWith(color: _mutedColor),
          )
              .animate()
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.3, end: 0, duration: 300.ms),
          const SizedBox(height: AppSpacing.sm),
          Text(
            slide.title,
            style: AppTypography.headingLarge.copyWith(color: _textColor),
          )
              .animate(delay: 60.ms)
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.3, end: 0, duration: 300.ms),
          const SizedBox(height: AppSpacing.md),
          Text(
            slide.body,
            style: AppTypography.bodyMedium.copyWith(color: _mutedColor, height: 1.6),
          )
              .animate(delay: 120.ms)
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.3, end: 0, duration: 300.ms),
          const Spacer(),
          Row(
            children: [
              // Page dots
              Row(
                children: List.generate(total, (i) {
                  final active = i == page;
                  return AnimatedContainer(
                    duration: 250.ms,
                    margin: const EdgeInsets.only(right: 6),
                    width: active ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? (slide.bgColor == AppColors.primary
                              ? AppColors.dark
                              : AppColors.primary)
                          : _mutedColor.withValues(alpha: 0.4),
                      borderRadius: AppRadius.pillBr,
                    ),
                  );
                }),
              ),
              const Spacer(),
              // Next / Get started button
              GestureDetector(
                onTap: onNext,
                child: AnimatedContainer(
                  duration: 200.ms,
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xxl,
                    vertical: 14,
                  ),
                  decoration: BoxDecoration(
                    color: slide.bgColor == AppColors.primary
                        ? AppColors.dark
                        : AppColors.primary,
                    borderRadius: AppRadius.pillBr,
                    boxShadow: slide.bgColor == AppColors.primary
                        ? AppShadows.md
                        : AppShadows.primary,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        isLast ? 'Get started' : 'Next',
                        style: AppTypography.buttonText.copyWith(
                          color: slide.bgColor == AppColors.primary
                              ? AppColors.white
                              : AppColors.dark,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        PhosphorIcons.arrowRight(PhosphorIconsStyle.bold),
                        size: 16,
                        color: slide.bgColor == AppColors.primary
                            ? AppColors.white
                            : AppColors.dark,
                      ),
                    ],
                  ),
                ),
              ).animate(delay: 200.ms).fadeIn(duration: 300.ms),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
        ],
      ),
    );
  }
}

class _Blob extends StatelessWidget {
  final double size;
  final Color color;
  const _Blob(this.size, this.color);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );
  }
}

class _Slide {
  final IconData icon;
  final Color bgColor;
  final Color circleColor;
  final Color iconColor;
  final String eyebrow;
  final String title;
  final String body;

  const _Slide({
    required this.icon,
    required this.bgColor,
    required this.circleColor,
    required this.iconColor,
    required this.eyebrow,
    required this.title,
    required this.body,
  });
}
