import 'dart:async';
import 'package:flutter/foundation.dart';
import '../models/app_user.dart';
import '../repositories/user_repository.dart';

/// Listens to users/{uid} live. When the admin sets isVip = true in the
/// Console, `isVip` changes here and the UI updates without a restart.
class UserViewModel extends ChangeNotifier {
  final String uid;
  final UserRepository _repo;
  StreamSubscription<AppUser?>? _sub;

  AppUser? user;
  String? error;

  UserViewModel(this.uid, {UserRepository? repo})
      : _repo = repo ?? UserRepository() {
    _sub = _repo.watchUser(uid).listen((u) {
      user = u;
      notifyListeners();
    }, onError: (_) {
      error = 'Could not load your profile.';
      notifyListeners();
    });
  }

  bool get isVip => user?.isVip ?? false;
  bool get paymentPending => user?.paymentPending ?? false;

  /// Returns true if the pending request was saved.
  Future<bool> requestVip() async {
    if (user == null) return false;
    try {
      await _repo.requestVip(uid, user!.email);
      return true;
    } catch (_) {
      error = 'Could not create VIP request. Check your connection.';
      notifyListeners();
      return false;
    }
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
