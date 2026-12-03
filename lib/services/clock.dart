import 'package:shared_preferences/shared_preferences.dart';

/// Some couriers' phones have the wrong date or time, and the API takes
/// `deliveredAt` at face value. We learn how far the phone is from the
/// server's clock (Date header) and correct for it. The offset is not
/// personal data, so it is safe to keep on the phone.
class ClockOffset {
  ClockOffset(this._prefs, {DateTime Function()? deviceNow})
      : _deviceNow = deviceNow ?? DateTime.now {
    offset = Duration(milliseconds: _prefs.getInt(_key) ?? 0);
  }

  static const _key = 'clock_offset_ms';
  final SharedPreferences _prefs;
  final DateTime Function() _deviceNow;
  late Duration offset;

  DateTime now() => _deviceNow().toUtc().add(offset);

  void noteServerTime(DateTime server) {
    offset = server.toUtc().difference(_deviceNow().toUtc());
    _prefs.setInt(_key, offset.inMilliseconds);
  }
}
