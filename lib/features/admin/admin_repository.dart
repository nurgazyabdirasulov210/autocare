import 'package:cloud_firestore/cloud_firestore.dart';

import '../../core/services/backend_callable.dart';

class AdminRepository {
  AdminRepository(this.db, this.backend);
  final FirebaseFirestore db;
  final BackendCallable backend;

  Stream<List<Map<String, dynamic>>> users(String role) => db
      .collection('users')
      .where('role', isEqualTo: role)
      .snapshots()
      .map((s) => [
            for (final d in s.docs) {...d.data(), 'uid': d.id}
          ]);

  Future<void> saveMaster(Map<String, dynamic> data) async {
    await backend('saveMaster', data);
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> brands() =>
      db.collection('brands').snapshots();

  Future<void> saveBrand(String name, List<String> models, {String? id}) =>
      db.collection('brands').doc(id).set({'name': name, 'models': models});

  Future<void> deleteBrand(String id) =>
      db.collection('brands').doc(id).delete();
}
