import 'package:get/get.dart';

import '../../data/services/auth_service.dart';
import '../../data/services/database_service.dart';
import '../../data/services/functions_service.dart';
import '../../modules/auth/controllers/auth_controller.dart';

/// App-wide dependencies (services + auth).
class InitialBinding extends Bindings {
  @override
  void dependencies() {
    Get.put<AuthService>(AuthService(), permanent: true);
    Get.put<DatabaseService>(DatabaseService(), permanent: true);
    Get.put<FunctionsService>(FunctionsService(), permanent: true);
    Get.put<AuthController>(AuthController(), permanent: true);
  }
}
