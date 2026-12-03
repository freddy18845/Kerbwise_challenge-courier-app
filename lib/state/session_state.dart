import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Who is using the app on this phone. The courier's own name is theirs to
/// keep, so it is safe to store (unlike customers' details).
///
/// This is a "who is this" screen, not security: the platform API has no login
/// endpoint, only one shared bearer token (see DECISIONS.md).
class SessionState extends ChangeNotifier {
  SessionState(this._prefs) : _name = _prefs.getString(_key);

  static const _key = 'courier_name';
  final SharedPreferences _prefs;
  String? _name;

  String? get name => _name;
  bool get signedIn => _name != null && _name!.isNotEmpty;

  /// Null when the name is fine, otherwise a message a courier would understand.
  static String? validate(String? value) {
    final t = (value ?? '').trim();
    if (t.isEmpty) return 'Type your name to get started.';
    if (t.length < 2) return 'Your name needs at least 2 letters.';
    if (t.length > 40) return 'That name is too long.';
    return null;
  }

  Future<bool> signIn(String raw) async {
    if (validate(raw) != null) return false;
    _name = raw.trim();
    await _prefs.setString(_key, _name!);
    notifyListeners();
    return true;
  }

  Future<void> signOut() async {
    _name = null;
    await _prefs.remove(_key);
    notifyListeners();
  }
}