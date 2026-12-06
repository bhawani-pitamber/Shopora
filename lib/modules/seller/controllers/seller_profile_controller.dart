import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';

import '../../../core/utils/image_helper.dart';
import '../../../core/utils/parse.dart';
import '../../../core/utils/ui.dart';
import '../../../data/models/seller_application.dart';
import '../../../data/services/database_service.dart';
import '../../../data/services/firebase_service.dart';

/// The seller's own store profile (`sellers/{uid}`).
class SellerProfileController extends GetxController {
  final DatabaseService _db = Get.find<DatabaseService>();

  final Rxn<SellerProfile> store = Rxn<SellerProfile>();
  final RxBool isLoading = true.obs;
  final RxBool isSaving = false.obs;
  StreamSubscription<DatabaseEvent>? _sub;

  String get _uid => FirebaseService.uid;

  @override
  void onInit() {
    super.onInit();
    _sub = _db.ref('sellers/$_uid').onValue.listen((event) {
      final map = asMap(event.snapshot.value);
      store.value = map.isEmpty ? null : SellerProfile.fromMap(_uid, map);
      isLoading.value = false;
    }, onError: (_) => isLoading.value = false);
  }

  @override
  void onClose() {
    _sub?.cancel();
    super.onClose();
  }

  Future<bool> save({
    required String storeName,
    required String description,
    required String phone,
    required String address,
    PickedImage? newLogo,
  }) async {
    try {
      isSaving.value = true;
      var logoUrl = store.value?.logoUrl ?? '';
      if (newLogo != null) {
        if (newLogo.bytes.length > 500 * 1024) {
          Ui.error('Store logo is too large for Realtime Database. Choose a smaller image.');
          return false;
        }
        logoUrl = newLogo.dataUri;
      }
      await _db.update('sellers/$_uid', {
        'storeName': storeName.trim(),
        'description': description.trim(),
        'phone': phone.trim(),
        'address': address.trim(),
        'logoUrl': logoUrl,
        'updatedAt': ServerValue.timestamp,
      });
      Ui.success('Store profile updated.');
      return true;
    } catch (e) {
      Ui.error('Could not save the store profile. Please try again.');
      return false;
    } finally {
      isSaving.value = false;
    }
  }
}
