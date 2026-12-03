import 'dart:collection';
import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

/// A delivery the courier has marked delivered but the server has not yet
/// confirmed. Stored on the phone so it survives lost signal and app restarts.
/// It holds only ids and money: no customer name, address or phone number.
class PendingCompletion {
  PendingCompletion({
    required this.deliveryId,
    required this.cashPence,
    required this.key,
    required this.deliveredAt,
    this.problem,
  });

  final int deliveryId;
  final int cashPence;
  final String key; // Idempotency-Key, the same for every try
  final DateTime deliveredAt; // when the parcel was handed over (corrected clock)
  String? problem; // set when the office must look at it

  bool get needsAttention => problem != null;

  Map<String, dynamic> toJson() => {
    'id': deliveryId,
    'cash': cashPence,
    'key': key,
    'at': deliveredAt.toUtc().toIso8601String(),
    'problem': problem,
  };

  factory PendingCompletion.fromJson(Map<String, dynamic> j) =>
      PendingCompletion(
        deliveryId: j['id'] as int,
        cashPence: j['cash'] as int,
        key: j['key'] as String,
        deliveredAt: DateTime.parse(j['at'] as String),
        problem: j['problem'] as String?,
      );
}

class Outbox {
  Outbox(this._prefs) {
    final raw = _prefs.getString(_storeKey);
    if (raw == null) return;
    try {
      for (final e in jsonDecode(raw) as List) {
        final p = PendingCompletion.fromJson(e as Map<String, dynamic>);
        _items[p.deliveryId] = p;
      }
    } catch (_) {
      // A damaged file must not stop the app from starting.
    }
  }

  static const _storeKey = 'pending_completions_v1';
  final SharedPreferences _prefs;
  final Map<int, PendingCompletion> _items = {};

  /// A read-only view, not a copy: reading it is free.
  Map<int, PendingCompletion> get items => UnmodifiableMapView(_items);

  PendingCompletion? get(int deliveryId) => _items[deliveryId];

  Future<void> put(PendingCompletion p) async {
    _items[p.deliveryId] = p;
    await _save();
  }

  Future<void> remove(int deliveryId) async {
    _items.remove(deliveryId);
    await _save();
  }

  Future<void> _save() => _prefs.setString(
      _storeKey, jsonEncode(_items.values.map((e) => e.toJson()).toList()));
}