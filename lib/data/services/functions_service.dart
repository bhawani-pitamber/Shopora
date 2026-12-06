import 'package:cloud_functions/cloud_functions.dart';

import '../../core/utils/app_exception.dart';
import '../../core/utils/parse.dart';
import 'firebase_service.dart';

/// Calls trusted Cloud Functions (orders, approvals, admin operations...).
class FunctionsService {
  Future<Map<String, dynamic>> call(
    String name, [
    Map<String, dynamic> data = const {},
  ]) async {
    try {
      final result =
          await FirebaseService.functions.httpsCallable(name).call<dynamic>(data);
      return asMap(result.data);
    } on FirebaseFunctionsException catch (e) {
      if (e.code == 'not-found' && (e.message ?? '').isEmpty) {
        throw const AppException(
          'Server function is not deployed yet. Deploy Cloud Functions first.',
        );
      }
      if (e.code == 'unauthenticated') {
        throw const AppException('Please sign in again.');
      }
      if (name == 'placeOrder' &&
          (e.code == 'internal' || e.code == 'unavailable')) {
        throw const AppException(
          'Order processing is unavailable. The Shopora order Cloud Function must be deployed before checkout can place orders.',
        );
      }
      throw AppException(e.message ?? 'Request failed (${e.code}).');
    } catch (e) {
      throw AppException('Network error. Please try again. ($e)');
    }
  }
}
