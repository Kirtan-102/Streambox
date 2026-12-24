import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/app_user.dart';

/// Reads the user profile live and creates VIP requests.
class UserRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  /// Live stream: fires again when the admin changes isVip in the Console.
  Stream<AppUser?> watchUser(String uid) {
    return _db.collection('users').doc(uid).snapshots().map((doc) {
      if (!doc.exists) return null;
      return AppUser.fromMap(uid, doc.data()!);
    });
  }

  /// Creates/updates the pending request and flags the profile.
  /// This does NOT grant VIP. Only the admin can set isVip.
  Future<void> requestVip(String uid, String email) async {
    final batch = _db.batch();
    batch.set(_db.collection('vipRequests').doc(uid), {
      'userId': uid,
      'email': email,
      'status': 'pending',
      'createdAt': FieldValue.serverTimestamp(),
    });
    batch.update(_db.collection('users').doc(uid), {'paymentPending': true});
    await batch.commit();
  }
}
