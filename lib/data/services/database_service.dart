import 'package:firebase_database/firebase_database.dart';

import '../../core/utils/parse.dart';
import 'firebase_service.dart';

/// Thin wrapper around Firebase Realtime Database.
class DatabaseService {
  DatabaseReference ref(String path) => FirebaseService.db.ref(path);

  /// Live stream of the children of [query] as a map.
  Stream<Map<String, dynamic>> watch(Query query) =>
      query.onValue.map((event) => asMap(event.snapshot.value));

  Future<Map<String, dynamic>> get(String path) async {
    final snap = await ref(path).get();
    return asMap(snap.value);
  }

  Future<bool> exists(String path) async => (await ref(path).get()).exists;

  Future<void> set(String path, Object? value) => ref(path).set(value);

  Future<void> update(String path, Map<String, Object?> value) =>
      ref(path).update(value);

  Future<void> remove(String path) => ref(path).remove();
}
