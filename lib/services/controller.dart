import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../enum/loadState.dart';
import '../enum/sumbitStatus.dart';
import 'api.dart';
import 'clock.dart';
import '../models/delivery.dart';
import 'money.dart';
import 'outbox.dart';




/// The numbers on the overview cards. Compared by value so the cards rebuild
/// only when a number actually changes.
class DeliveryStats {
  const DeliveryStats(this.total, this.todo, this.done, this.cashToCollectPence,
      this.cashTotalPence);
  final int total;
  final int todo;
  final int done;
  final int cashToCollectPence; // cash still to be collected on to-do orders
  final int cashTotalPence; // all cash orders today

  @override
  bool operator ==(Object other) =>
      other is DeliveryStats &&
          other.total == total &&
          other.todo == todo &&
          other.done == done &&
          other.cashToCollectPence == cashToCollectPence &&
          other.cashTotalPence == cashTotalPence;

  @override
  int get hashCode =>
      Object.hash(total, todo, done, cashToCollectPence, cashTotalPence);
}

class SubmitResult {
  const SubmitResult(this.status, this.message);
  final SubmitStatus status;
  final String message;
  bool get accepted =>
      status == SubmitStatus.sent || status == SubmitStatus.queued;
}
class DetailData {
  const DetailData(this.delivery, this.waiting, this.problem);
  final Delivery? delivery;
  final bool waiting;
  final String? problem;

  @override
  bool operator ==(Object other) =>
      other is DetailData &&
          other.delivery == delivery &&
          other.waiting == waiting &&
          other.problem == problem;

  @override
  int get hashCode => Object.hash(delivery, waiting, problem);
}

class CourierController extends ChangeNotifier {
  CourierController({
    required this.api,
    required this.outbox,
    required this.clock,
    this.retryEvery = const Duration(seconds: 20),
  });

  final CourierApi api;
  final Outbox outbox;
  final ClockOffset clock;
  final Duration retryEvery;

  LoadState loadState = LoadState.loading;
  String? error; // shown when there is no list at all
  String? staleNotice; // shown above an older list when a refresh fails
  int skipped = 0; // rows we could not read
  List<Delivery> _deliveries = const [];
  List<Delivery> get deliveries => _deliveries;
  set deliveries(List<Delivery> v) {
    _deliveries = v;
    _todo = null;
    _done = null;
    _doneNewestFirst = null;
    _stats = null;
  }

  // To do / Done are worked out once per change, not once per read.
  List<Delivery>? _todo;
  List<Delivery>? _done;
  List<Delivery>? _doneNewestFirst;
  DeliveryStats? _stats;

  /// Ids with a request in flight. Set synchronously, before any await, so a
  /// double tap (or the retry timer) cannot start a second request.
  final Set<int> _sending = {};
  bool _flushing = false;
  bool _disposed = false;
  Timer? _timer;

  void start() {
    load();
    _timer = Timer.periodic(retryEvery, (_) => flush());
  }

  @override
  void dispose() {
    _disposed = true;
    _timer?.cancel();
    super.dispose();
  }

  void _notify() {
    _todo = null;
    _done = null;
    _doneNewestFirst = null;
    _stats = null;
    if (!_disposed) notifyListeners();
  }

  // ---- reading -----------------------------------------------------------

  PendingCompletion? _pending(int id) => outbox.get(id);

  bool isWaiting(int id) {
    final p = _pending(id);
    return p != null && !p.needsAttention;
  }

  String? problemFor(int id) => _pending(id)?.problem;

  List<PendingCompletion> get attention =>
      outbox.items.values.where((p) => p.needsAttention).toList();

  int get waitingCount =>
      outbox.items.values.where((p) => !p.needsAttention).length;

  bool isDone(Delivery d) => d.isDelivered || isWaiting(d.id);

  void _partition() {
    final todo = <Delivery>[];
    final done = <Delivery>[];
    for (final d in _deliveries) {
      (isDone(d) ? done : todo).add(d);
    }
    int byTime(Delivery a, Delivery b) => a.scheduledAt.compareTo(b.scheduledAt);
    todo.sort(byTime);
    done.sort(byTime);
    _todo = List.unmodifiable(todo);
    _done = List.unmodifiable(done);
    _doneNewestFirst = List.unmodifiable(done.reversed);
    var toCollect = 0;
    var cashTotal = 0;
    for (final d in _deliveries) {
      if (d.isCash) cashTotal += d.cashDuePence;
    }
    for (final d in todo) {
      if (d.isCash) toCollect += d.cashDuePence;
    }
    _stats = DeliveryStats(
        _deliveries.length, todo.length, done.length, toCollect, cashTotal);
  }

  /// Completed deliveries, latest first (for the Transactions screen).
  List<Delivery> get doneNewestFirst {
    if (_doneNewestFirst == null) _partition();
    return _doneNewestFirst!;
  }

  DeliveryStats get stats {
    if (_stats == null) _partition();
    return _stats!;
  }

  /// Same list object until something changes. Do not modify it.
  List<Delivery> get todo {
    if (_todo == null) _partition();
    return _todo!;
  }

  List<Delivery> get done {
    if (_done == null) _partition();
    return _done!;
  }

  Delivery? byId(int id) {
    for (final d in deliveries) {
      if (d.id == id) return d;
    }
    return null;
  }

  Future<void> load() async {
    if (deliveries.isEmpty) {
      loadState = LoadState.loading;
      _notify();
    }
    try {
      final r = await api.fetchDeliveries();
      deliveries = r.items;
      skipped = r.skipped;
      staleNotice = null;
      error = null;
      loadState = LoadState.ready;
    } on ApiException catch (e) {
      // Never throw away a list we already have because a refresh failed.
      if (deliveries.isEmpty) {
        loadState = LoadState.failed;
        error = e.message;
      } else {
        staleNotice = '${e.message} Showing the list from earlier.';
      }
    }
    _notify();
    unawaited(flush());
  }

  /// Fetches notes and the exact cash due for one delivery. Failure is fine:
  /// the courier still has everything from the list.
  Future<void> loadDetail(int id) async {
    try {
      final d = await api.fetchDetail(id);
      deliveries = [
        for (final x in deliveries)
          x.id == id
              ? x.copyWith(
            notes: d.notes,
            cashDuePence: d.cashDuePence,
          )
              : x
      ];
      _notify();
    } on ApiException {
      // keep what we have
    }
  }

  // ---- marking delivered -------------------------------------------------

  SubmitResult _refuse(String m) => SubmitResult(SubmitStatus.refused, m);

  String _newKey(int id) =>
      '$id-${DateTime.now().microsecondsSinceEpoch}-${Random().nextInt(1 << 30)}';

  Future<SubmitResult> submitDelivered(Delivery d, String cashInput) async {
    if (_sending.contains(d.id) || _pending(d.id) != null || d.isDelivered) {
      return const SubmitResult(
          SubmitStatus.duplicate, 'This delivery is already recorded.');
    }
    _sending.add(d.id); // before any await: this is the double-tap guard
    try {
      var cash = 0;
      if (d.isCash) {
        final entered = parsePence(cashInput);
        if (entered == null) {
          return _refuse('Type the cash in pounds, like 40 or 40.50.');
        }
        if (entered != d.cashDuePence) {
          return _refuse(
              'You typed ${formatPence(entered)} but this order needs '
                  '${formatPence(d.cashDuePence)}. Check the cash and try again.');
        }
        cash = entered;
      }

      final p = PendingCompletion(
        deliveryId: d.id,
        cashPence: cash,
        key: _newKey(d.id),
        deliveredAt: clock.now(),
      );
      await outbox.put(p); // on the phone before anything goes on the network
      _notify();

      final r = await _send(p);
      switch (r.outcome) {
        case CompleteOutcome.delivered:
        case CompleteOutcome.alreadyDelivered:
          return const SubmitResult(SubmitStatus.sent, 'Delivered. Recorded.');
        case CompleteOutcome.retryLater:
          return const SubmitResult(SubmitStatus.queued,
              'No signal. Saved on this phone. It will send by itself.');
        case CompleteOutcome.cashMismatch:
        // The office has a different amount from our list. Nothing was
        // recorded, so take it back off the queue and let the courier retry.
          await outbox.remove(d.id);
          final expected = r.expectedPence;
          if (expected != null) {
            deliveries = [
              for (final x in deliveries)
                x.id == d.id ? x.copyWith(cashDuePence: expected) : x
            ];
          }
          _notify();
          return _refuse(r.message ?? 'The office refused this amount.');
        default:
          return _refuse(r.message ?? 'The office could not record this.');
      }
    } finally {
      _sending.remove(d.id);
    }
  }

  /// One attempt. Success clears the queue entry; "try later" leaves it;
  /// anything else flags it for the office. Never silently drops a delivery.
  Future<CompleteResult> _send(PendingCompletion p) async {
    final r = await api.complete(
      id: p.deliveryId,
      cashPence: p.cashPence,
      key: p.key,
      deliveredAt: p.deliveredAt,
    );
    if (r.success) {
      await outbox.remove(p.deliveryId);
      deliveries = [
        for (final x in deliveries)
          x.id == p.deliveryId ? x.copyWith(status: 'delivered') : x
      ];
    } else if (r.outcome != CompleteOutcome.retryLater) {
      p.problem = r.message ?? 'The office could not record this delivery.';
      await outbox.put(p);
    }
    // "Try later" changes nothing, so it must not rebuild the screen.
    if (r.outcome != CompleteOutcome.retryLater) _notify();
    return r;
  }

  /// Sends everything waiting, oldest first. Stops after two "try later"
  /// answers in a row, so a dead zone is not hammered.
  Future<void> flush() async {
    if (_flushing) return;
    _flushing = true;
    try {
      final waiting =
      outbox.items.values.where((p) => !p.needsAttention).toList();
      var failedInARow = 0;
      for (final p in waiting) {
        if (_sending.contains(p.deliveryId)) continue;
        _sending.add(p.deliveryId);
        final CompleteResult r;
        try {
          r = await _send(p);
        } finally {
          _sending.remove(p.deliveryId);
        }
        if (r.outcome == CompleteOutcome.retryLater) {
          // One delivery can be stuck on its own (a slow or busy answer), so a
          // single failure must not hold up the ones behind it. Two in a row
          // looks like a dead zone: stop and try again on the next tick.
          if (++failedInARow >= 2) break;
        } else {
          failedInARow = 0;
        }
      }
    } finally {
      _flushing = false;
    }
    // No _notify() here: each send that changed something already notified.
    // The 20-second timer must not rebuild the screen when nothing happened.
  }

  /// The courier has read a "needs the office" note.
  Future<void> dismiss(int deliveryId) async {
    await outbox.remove(deliveryId);
    _notify();
  }
}