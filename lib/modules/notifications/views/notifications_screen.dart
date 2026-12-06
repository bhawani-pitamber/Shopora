import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../app/theme/app_colors.dart';
import '../../../core/utils/parse.dart';
import '../../../core/widgets/app_widgets.dart';
import '../../../core/widgets/common_widgets.dart';
import '../controllers/notification_controller.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  IconData _icon(String type) {
    switch (type) {
      case 'order':
        return Icons.receipt_long_rounded;
      case 'product':
        return Icons.inventory_2_outlined;
      case 'seller':
        return Icons.storefront_outlined;
      default:
        return Icons.notifications_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = Get.find<NotificationController>();
    final t = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Notifications'),
        actions: [
          TextButton(onPressed: c.markAllRead, child: const Text('Mark all read')),
        ],
      ),
      body: Obx(() {
        if (c.isLoading.value) return const LoadingView();
        if (c.items.isEmpty) {
          return const AppEmptyState(
            icon: Icons.notifications_none_rounded,
            title: 'No notifications',
            message: 'Updates about your orders and account will show up here.',
          );
        }
        return ListView.separated(
          padding: const EdgeInsets.all(16),
          itemCount: c.items.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (_, i) {
            final n = c.items[i];
            return AppCard(
              onTap: () => c.markRead(n),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(9),
                    decoration: BoxDecoration(
                      color: n.isRead ? AppColors.divider : AppColors.primaryLight,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(_icon(n.type),
                        size: 20, color: n.isRead ? AppColors.grey : AppColors.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(n.title,
                            style: t.titleSmall?.copyWith(
                                fontWeight: n.isRead ? FontWeight.w500 : FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(n.message, style: t.bodyMedium),
                        const SizedBox(height: 4),
                        Text(formatDate(n.createdAt), style: t.bodySmall),
                      ],
                    ),
                  ),
                  if (!n.isRead)
                    Container(
                      height: 9,
                      width: 9,
                      margin: const EdgeInsets.only(top: 4),
                      decoration: const BoxDecoration(
                          color: AppColors.primary, shape: BoxShape.circle),
                    ),
                ],
              ),
            );
          },
        );
      }),
    );
  }
}
