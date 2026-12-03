import 'package:flutter/foundation.dart';

import '../models/delivery.dart';

enum DeliveryTab { todo, done, transactions }

/// UI state for the delivery list: the search text and how many rows each tab
/// shows. It is separate from [CourierController] (which owns the data and the
/// network) so the two can change independently, and so this logic is plain
/// Dart that can be unit-tested without a screen.
class DeliveryListState extends ChangeNotifier {
  DeliveryListState({this.pageSize = 10})
      : _visible = {
    DeliveryTab.todo: pageSize,
    DeliveryTab.done: pageSize,
    DeliveryTab.transactions: pageSize,
  };

  final int pageSize;
  final Map<DeliveryTab, int> _visible;
  String _query = '';
  DeliveryTab _tab = DeliveryTab.todo;

  DeliveryTab get tab => _tab;
  String get query => _query;
  bool get isSearching => _query.isNotEmpty;
  int visibleCount(DeliveryTab tab) => _visible[tab]!;

  /// Changing the search starts both tabs again from the first page.
  /// A refresh does NOT reset paging: the courier keeps their place.
  void setQuery(String value) {
    final q = value.trim().toLowerCase();
    if (q == _query) return;
    _query = q;
    _visible[DeliveryTab.todo] = pageSize;
    _visible[DeliveryTab.done] = pageSize;
    _visible[DeliveryTab.transactions] = pageSize;
    notifyListeners();
  }

  void setTab(DeliveryTab t) {
    if (t == _tab) return;
    _tab = t;
    notifyListeners();
  }

  void clearSearch() => setQuery('');

  List<Delivery> filter(List<Delivery> all) {
    if (_query.isEmpty) return all;
    return all
        .where((d) =>
    d.customerName.toLowerCase().contains(_query) ||
        d.line1.toLowerCase().contains(_query) ||
        d.area.toLowerCase().contains(_query) ||
        d.id.toString().contains(_query))
        .toList();
  }

  /// The slice of [filtered] that is currently shown.
  List<Delivery> visible(DeliveryTab tab, List<Delivery> filtered) =>
      filtered.take(_visible[tab]!).toList();

  int remaining(DeliveryTab tab, int filteredLength) {
    final left = filteredLength - _visible[tab]!;
    return left > 0 ? left : 0;
  }

  /// Shows one more page. If [from] is given, it only acts when the tab still
  /// shows exactly that many rows, so two scroll events in the same frame
  /// cannot add two pages.
  void showMore(DeliveryTab tab, {int? from}) {
    if (from != null && _visible[tab] != from) return;
    _visible[tab] = _visible[tab]! + pageSize;
    notifyListeners();
  }
}