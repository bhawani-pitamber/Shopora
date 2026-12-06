import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../core/widgets/app_widgets.dart';
import '../controllers/notification_controller.dart';
import 'notifications_screen.dart';

/// App-bar bell with an unread dot.
class NotificationBell extends StatelessWidget {
  const NotificationBell({super.key});

  @override
  Widget build(BuildContext context) {
    final c = Get.find<NotificationController>();
    return Obx(
      () => AppRoundButton(
        icon: Icons.notifications_none_rounded,
        tooltip: 'Notifications',
        showDot: c.unreadCount > 0,
        onTap: () => Get.to(() => const NotificationsScreen()),
      ),
    );
  }
}
