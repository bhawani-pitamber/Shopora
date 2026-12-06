import 'dart:async';

import 'package:firebase_core/firebase_core.dart' show FirebaseException;
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';

import '../../../core/utils/image_helper.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../data/models/seller_application.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/firebase_service.dart';
import '../../auth/controllers/auth_controller.dart';

/// Customer-side "Become a seller" flow with live application status.
class SellerApplicationController extends GetxController {
  final DatabaseService _db = Get.find<DatabaseService>();

  final Rxn<SellerApplication> application = Rxn<SellerApplication>();
  final RxBool isLoading = true.obs;
  final RxBool isSubmitting = false.obs;
  StreamSubscription<DatabaseEvent>? _sub;

  String get _uid => FirebaseService.uid;

  @override
  void onInit() {
    super.onInit();
    _sub = _db.ref('sellerApplications/$_uid').onValue.listen((event) {
      final map = asMap(event.snapshot.value);
      final previous = application.value?.status;
      application.value = map.isEmpty ? null : SellerApplication.fromMap(_uid, map);
      isLoading.value = false;
      if (previous == 'pending' && application.value?.isApproved == true) {
        Ui.success('Your seller application was approved!', title: 'Congratulations');
      }
    }, onError: (_) => isLoading.value = false);
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  Future<bool> submit({
    required String fullName,
    required String storeName,
    required String description,
    required String phone,
    required String address,
    PickedImage? logo,
  }) async {
    try {
      isSubmitting.value = true;
      final user = FirebaseService.currentUser;
      if (user == null) {
        Ui.error('Please sign in again before submitting your application.');
        return false;
      }
      if (!user.emailVerified) {
        Ui.error('Verify your email before submitting a seller application.');
        return false;
      }

      var logoUrl = '';
      if (logo != null) {
        if (logo.bytes.length > 500 * 1024) {
          Ui.error('Store logo is too large for Realtime Database. Choose a smaller image.');
          return false;
        }
        logoUrl = logo.dataUri;
      }

      await _db.set('sellerApplications/$_uid', {
        'uid': _uid,
        'fullName': fullName.trim(),
        'email': user.email ?? '',
        'storeName': storeName.trim(),
        'description': description.trim(),
        'phone': phone.trim(),
        'address': address.trim(),
        'logoUrl': logoUrl,
        'status': 'pending',
        'rejectionReason': '',
        'createdAt': ServerValue.timestamp,
        'updatedAt': ServerValue.timestamp,
      });
      Ui.success('Application sent for admin approval.');
      return true;
    } on FirebaseException catch (e) {
      debugPrint('Seller application submission failed: ${e.code} ${e.message}');
      final message = switch (e.code) {
        'permission-denied' || 'permission_denied' || 'unauthorized' =>
          'Submission was denied. Verify your email and try again. If it continues, check the deployed Realtime Database rules.',
        'network-request-failed' || 'unavailable' =>
          'Could not reach Firebase. Check your internet connection and try again.',
        _ => 'Could not submit your seller application (${e.code}).',
      };
      Ui.error(message);
      return false;
    } catch (e) {
      debugPrint('Seller application submission failed: $e');
      Ui.error('Could not submit your seller application. Please try again.');
      return false;
    } finally {
      isSubmitting.value = false;
    }
  }

  /// After approval the token must be refreshed to receive the seller claim.
  Future<void> openSellerDashboard() async {
    await Get.find<AuthController>().goHome();
  }
}
