import 'dart:async';

import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../core/utils/image_helper.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../data/models/app_user.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/firebase_service.dart';

class CustomerProfileController extends GetxController {
  final DatabaseService _db = Get.find<DatabaseService>();

  final Rxn<AppUser> profile = Rxn<AppUser>();
  final RxBool isSaving = false.obs;
  StreamSubscription<DatabaseEvent>? _sub;

  String get _uid => FirebaseService.uid;

  @override
  void onInit() {
    super.onInit();
    _sub = _db.ref('users/$_uid').onValue.listen((event) {
      final map = asMap(event.snapshot.value);
      if (map.isNotEmpty) profile.value = AppUser.fromMap(_uid, map);
    });
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  Future<bool> save({
    required String name,
    required String phone,
    required String address,
  }) async {
    try {
      isSaving.value = true;
      await _db.update('users/$_uid', {
        'name': name.trim(),
        'phone': phone.trim(),
        'address': address.trim(),
        'updatedAt': ServerValue.timestamp,
      });
      await FirebaseService.currentUser?.updateDisplayName(name.trim());
      Ui.success('Profile updated.');
      return true;
    } catch (_) {
      Ui.error('Could not save your profile.');
      return false;
    } finally {
      isSaving.value = false;
    }
  }

  Future<void> changePhoto() async {
    try {
      isSaving.value = true;
      final picked = await pickImage();
      if (picked == null) return;
      if (picked.bytes.length > 500 * 1024) {
        Ui.error('Photo is too large for Realtime Database. Please choose a smaller image.');
        return;
      }
      if (_uid.isEmpty) throw StateError('No signed-in user is available.');

      await _db.update('users/$_uid', {
        'profileImage': picked.dataUri,
        'updatedAt': ServerValue.timestamp,
      });
      Ui.success('Profile photo updated.');
    } on FirebaseException catch (error) {
      debugPrint('Profile photo upload failed: ${error.code} ${error.message}');
      Ui.error(_photoUploadError(error));
    } catch (_) {
      Ui.error('Could not upload the photo.');
    } finally {
      isSaving.value = false;
    }
  }

  String _photoUploadError(FirebaseException error) {
    return switch (error.code) {
      'unauthorized' || 'permission-denied' || 'permission_denied' =>
        'Upload permission was denied. Please sign in again or contact support.',
      'canceled' => 'Photo upload was canceled.',
      'retry-limit-exceeded' || 'unknown' =>
        'Photo upload failed. Check your connection and try again.',
      'object-not-found' => 'The uploaded photo could not be found.',
      _ => 'Could not upload the photo (${error.code}).',
    };
  }
}
