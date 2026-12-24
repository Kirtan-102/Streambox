/// A user profile stored in Firestore: users/{uid}
class AppUser {
  final String uid;
  final String email;
  final bool isVip;
  final bool paymentPending;

  const AppUser({
    required this.uid,
    required this.email,
    required this.isVip,
    required this.paymentPending,
  });

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    return AppUser(
      uid: uid,
      email: data['email'] ?? '',
      isVip: data['isVip'] ?? false,
      paymentPending: data['paymentPending'] ?? false,
    );
  }
}
