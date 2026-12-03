import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/delivery.dart';
import 'money.dart';

const defaultBaseUrl =
String.fromEnvironment('BASE_URL', defaultValue: 'http://10.0.2.2:4000');
const defaultToken =
String.fromEnvironment('API_TOKEN', defaultValue: 'courier-demo-token');

const _noSignal = 'No signal. Check your connection and try again.';

class ApiException implements Exception {
  ApiException(this.message);
  final String message;
  @override
  String toString() => message;
}

class FetchResult {
  FetchResult(this.items, this.skipped);
  final List<Delivery> items;
  final int skipped; // rows we could not read
}

enum CompleteOutcome {
  delivered,
  alreadyDelivered, // an earlier try of ours got through: this is success
  cashMismatch,
  reassigned,
  notFound,
  retryLater, // no signal, timeout, 429, 5xx: safe to send again with the same key
  rejected,
}

class CompleteResult {
  const CompleteResult(this.outcome, {this.expectedPence, this.message});
  final CompleteOutcome outcome;
  final int? expectedPence;
  final String? message;
  bool get success =>
      outcome == CompleteOutcome.delivered ||
          outcome == CompleteOutcome.alreadyDelivered;
}

class CourierApi {
  CourierApi({
    http.Client? client,
    this.baseUrl = defaultBaseUrl,
    this.token = defaultToken,
    this.timeout = const Duration(seconds: 12),
    this.onServerTime,
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final String baseUrl;
  final String token;
  final Duration timeout;

  /// Called with the server's clock (from the Date header) on every answer, so
  /// the app can correct for phones with the wrong date or time.
  final void Function(DateTime serverTime)? onServerTime;

  Map<String, String> get _headers =>
      {'Authorization': 'Bearer $token', 'Accept': 'application/json'};

  void _noteTime(http.Response res) {
    final h = res.headers['date'];
    if (h == null) return;
    try {
      onServerTime?.call(HttpDate.parse(h));
    } catch (_) {}
  }

  Future<http.Response> _get(Uri uri) async {
    try {
      final res = await _client.get(uri, headers: _headers).timeout(timeout);
      _noteTime(res);
      if (res.statusCode == 200) return res;
      if (res.statusCode == 401) {
        throw ApiException('This app is not signed in. Please call the office.');
      }
      if (res.statusCode == 429 || res.statusCode >= 500) {
        throw ApiException('The system is busy. Try again in a minute.');
      }
      throw ApiException('Something went wrong (${res.statusCode}). Try again.');
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw ApiException(_noSignal);
    } on SocketException {
      throw ApiException(_noSignal);
    } on http.ClientException {
      throw ApiException(_noSignal);
    }
  }

  /// Every delivery, following `next` until it is null. De-duplicated by id.
  /// Rows we cannot read are counted, not fatal.
  Future<FetchResult> fetchDeliveries() async {
    final byId = <int, Delivery>{};
    var skipped = 0;
    int? after;
    for (var page = 0; page < 40; page++) {
      final uri = Uri.parse('$baseUrl/deliveries').replace(queryParameters: {
        'limit': '25',
        if (after != null) 'after': '$after',
      });
      final res = await _get(uri);
      final Map<String, dynamic> body;
      try {
        body = jsonDecode(res.body) as Map<String, dynamic>;
      } catch (_) {
        throw ApiException(
            'The list came back in a form this app cannot read. Tell the office.');
      }
      for (final raw in (body['items'] as List? ?? const [])) {
        try {
          final d = Delivery.fromJson(raw as Map<String, dynamic>);
          byId[d.id] = d;
        } catch (_) {
          skipped++;
        }
      }
      final next = body['next'];
      final nextCursor = next is num ? next.toInt() : null;
      if (nextCursor == null || nextCursor == after) break;
      after = nextCursor;
    }
    return FetchResult(byId.values.toList(), skipped);
  }

  Future<Delivery> fetchDetail(int id) async {
    final res = await _get(Uri.parse('$baseUrl/deliveries/$id'));
    try {
      return Delivery.fromJson(jsonDecode(res.body) as Map<String, dynamic>);
    } catch (_) {
      throw ApiException('This delivery came back in a form this app cannot read.');
    }
  }

  /// Marks a delivery delivered. [key] must be the same for every try of the
  /// same delivery: that is what makes a repeat safe.
  Future<CompleteResult> complete({
    required int id,
    required int cashPence,
    required String key,
    DateTime? deliveredAt,
  }) async {
    try {
      final res = await _client
          .post(
        Uri.parse('$baseUrl/deliveries/$id/complete'),
        headers: {
          ..._headers,
          'Content-Type': 'application/json',
          'Idempotency-Key': key,
        },
        body: jsonEncode({
          'cashCollected': cashPence / 100,
          if (deliveredAt != null)
            'deliveredAt': deliveredAt.toUtc().toIso8601String(),
        }),
      )
          .timeout(timeout);
      _noteTime(res);
      Map<String, dynamic> body = const {};
      try {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) body = decoded;
      } catch (_) {}
      final code = body['code'];
      switch (res.statusCode) {
        case 200:
          return const CompleteResult(CompleteOutcome.delivered);
        case 409:
          if (code == 'already_delivered') {
            return const CompleteResult(CompleteOutcome.alreadyDelivered);
          }
          if (code == 'reassigned') {
            return const CompleteResult(CompleteOutcome.reassigned,
                message:
                'This delivery now belongs to another courier. Tell the office.');
          }
          return const CompleteResult(CompleteOutcome.rejected,
              message: 'The office could not record this delivery. Tell the office.');
        case 404:
          return const CompleteResult(CompleteOutcome.notFound,
              message: 'The office does not know this delivery. Tell the office.');
        case 422:
          final expected = parsePence(body['expected']);
          if (code == 'cash_mismatch' && expected != null) {
            return CompleteResult(CompleteOutcome.cashMismatch,
                expectedPence: expected,
                message:
                'The office expects ${formatPence(expected)} for this order. Nothing was recorded.');
          }
          return const CompleteResult(CompleteOutcome.rejected,
              message: 'The office refused this delivery. Tell the office.');
        default:
        // 401, 429, 5xx and anything unexpected: nothing was recorded that
        // we know of, and a repeat with the same key is safe.
          return const CompleteResult(CompleteOutcome.retryLater);
      }
    } on TimeoutException {
      return const CompleteResult(CompleteOutcome.retryLater);
    } on SocketException {
      return const CompleteResult(CompleteOutcome.retryLater);
    } on http.ClientException {
      return const CompleteResult(CompleteOutcome.retryLater);
    }
  }
}