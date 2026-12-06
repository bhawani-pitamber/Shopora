import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';

import '../../../core/utils/parse.dart';
import '../../../data/models/app_notification.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/firebase_service.dart';

/// In-app notifications (`notifications/{uid}`), shared by all three roles.
class NotificationController extends GetxController {
  final DatabaseService _db = Get.find<DatabaseService>();

  final RxList<AppNotification> items = <AppNotification>[].obs;
  final RxBool isLoading = true.obs;
  StreamSubscription<DatabaseEvent>? _sub;

  String get _uid => FirebaseService.uid;
  int get unreadCount => items.where((n) => !n.isRead).length;

  @override
  void onInit() {
    super.onInit();
    // Push keys are chronological, so limitToLast gives the newest 100.
    _sub = _db.ref('notifications/$_uid').limitToLast(100).onValue.listen((event) {
      final map = asMap(event.snapshot.value);
      final list = map.entries
          .map((e) => AppNotification.fromMap(e.key, asMap(e.value)))
          .toList()
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      items.assignAll(list);
      isLoading.value = false;
    }, onError: (_) => isLoading.value = false);
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  Future<void> markRead(AppNotification n) async {
    if (n.isRead) return;
    await _db.update('notifications/$_uid/${n.id}', {'isRead': true});
  }

  Future<void> markAllRead() async {
    final updates = <String, Object?>{
      for (final n in items.where((n) => !n.isRead)) '${n.id}/isRead': true,
    };
    if (updates.isEmpty) return;
    await _db.update('notifications/$_uid', updates);
  }
}
