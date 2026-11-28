import 'package:flutter/foundation.dart';

import '../storage/citizen_storage.dart';

class CitizenSessionManager extends ChangeNotifier {
  CitizenSessionManager({required this.storage});

  final CitizenStorage storage;
  bool _invalidating = false;
  bool _sessionExpired = false;

  bool get sessionExpired => _sessionExpired;

  Future<void> invalidate() async {
    if (_invalidating || _sessionExpired) return;
    _invalidating = true;
    try {
      await storage.clearSession();
      _sessionExpired = true;
      notifyListeners();
    } finally {
      _invalidating = false;
    }
  }

  void markAuthenticated() {
    if (!_sessionExpired) return;
    _sessionExpired = false;
    notifyListeners();
  }
}
