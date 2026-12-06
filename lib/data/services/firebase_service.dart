import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

import '../../core/constants/app_constants.dart';

/// Single place that exposes the Firebase SDK instances.
class FirebaseService {
  FirebaseService._();

  static FirebaseAuth get auth => FirebaseAuth.instance;
  static FirebaseDatabase get db => FirebaseDatabase.instance;
  static FirebaseFunctions get functions =>
      FirebaseFunctions.instanceFor(region: AppConstants.functionsRegion);

  static User? get currentUser => auth.currentUser;
  static String get uid => auth.currentUser?.uid ?? '';
}
