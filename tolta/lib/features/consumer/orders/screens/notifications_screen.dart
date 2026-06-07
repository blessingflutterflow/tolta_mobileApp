import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_spacing.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../shared/widgets/tolta_app_bar.dart';
import '../../../../shared/widgets/tolta_badge.dart';

class _MockNotif {
  final String title;
  final String body;
  final String time;
  final ToltaBadgeVariant variant;
  final bool unread;

  const _MockNotif({
    required this.title,
    required this.body,
    required this.time,
    required this.variant,
    this.unread = false,
  });
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  static const _notifs = [
    _MockNotif(
      title: 'Order on the way 🚗',
      body: 'Your order TB-2847 has been picked up and is heading to you.',
      time: '25 min ago',
      variant: ToltaBadgeVariant.info,
      unread: true,
    ),
    _MockNotif(
      title: 'Order confirmed ✅',
      body: "Mama Thembi's has confirmed your order TB-1923.",
      time: '1 hr ago',
      variant: ToltaBadgeVariant.success,
      unread: true,
    ),
    _MockNotif(
      title: 'Order delivered 🎉',
      body: 'Your order TB-8841 was delivered. Enjoy!',
      time: 'Yesterday',
      variant: ToltaBadgeVariant.success,
    ),
    _MockNotif(
      title: 'Welcome to Tolta!',
      body: 'Fresh groceries from local traders, delivered to your door.',
      time: '2 days ago',
      variant: ToltaBadgeVariant.primary,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.white,
      appBar: ToltaAppBar(title: 'Notifications', variant: ToltaAppBarVariant.light),
      body: ListView.separated(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        itemCount: _notifs.length,
        separatorBuilder: (_, _) => const Divider(height: 1, indent: AppSpacing.xl),
        itemBuilder: (context, i) {
          final n = _notifs[i];
          return _NotifTile(notif: n)
              .animate(delay: Duration(milliseconds: i * 60))
              .fadeIn(duration: 300.ms)
              .slideY(begin: 0.05, end: 0);
        },
      ),
    );
  }
}

class _NotifTile extends StatelessWidget {
  final _MockNotif notif;
  const _NotifTile({required this.notif});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: notif.unread ? AppColors.primaryLight : AppColors.white,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xl, vertical: AppSpacing.lg),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon
          Container(
            width: 40, height: 40,
            decoration: BoxDecoration(color: AppColors.dark, borderRadius: AppRadius.smBr),
            child: Icon(
              PhosphorIcons.bell(PhosphorIconsStyle.fill),
              size: 18,
              color: AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          // Content
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(notif.title, style: AppTypography.labelMedium),
                    ),
                    if (notif.unread)
                      Container(
                        width: 8, height: 8,
                        decoration: const BoxDecoration(
                          color: AppColors.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  notif.body,
                  style: AppTypography.bodySmall.copyWith(
                    color: AppColors.muted,
                    letterSpacing: 0,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 6),
                Text(notif.time, style: AppTypography.caption),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
