// import 'dart:async';
// import 'dart:convert';
// import 'dart:io';
//
// import 'package:courier/services/api.dart';
// import 'package:courier/services/clock.dart';
// import 'package:courier/services/controller.dart';
// import 'package:courier/models/delivery.dart';
// import 'package:courier/services/money.dart';
// import 'package:courier/services/outbox.dart';
// import 'package:flutter_test/flutter_test.dart';
// import 'package:http/http.dart' as http;
// import 'package:http/testing.dart';
// import 'package:shared_preferences/shared_preferences.dart';
//
// import '../enum/loadState.dart';
// import '../enum/sumbitStatus.dart';
//
// Map<String, dynamic> row(int id,
//     {Object amount = 40, String mode = 'cash', Object? cashDue}) =>
//     {
//       'id': id,
//       'customerName': 'Test Person $id',
//       'phone': '+447400000000',
//       'address': {'line1': '1 Test Street', 'area': 'Hackney'},
//       'items': 1,
//       'amount': amount,
//       'currency': 'GBP',
//       'paymentMode': mode,
//       'status': 'assigned',
//       'scheduledAt': '2026-12-02T09:00:00Z',
//       'channel': 'website',
//       if (cashDue != null) 'cashDue': cashDue,
//     };
//
// Delivery cashDelivery({Object amount = 40}) =>
//     Delivery.fromJson(row(7, amount: amount));
// Delivery paidDelivery() => Delivery.fromJson(row(8, mode: 'paid'));
//
// class Rig {
//   Rig(this.controller, this.requests, this.prefs);
//   final CourierController controller;
//   final List<http.Request> requests;
//   final SharedPreferences prefs;
//   Map<String, dynamic> body(int i) =>
//       jsonDecode(requests[i].body) as Map<String, dynamic>;
// }
//
// Future<Rig> rig(
//     Future<http.Response> Function(http.Request req, int n) handler, {
//       DateTime Function()? deviceNow,
//       Duration? offset,
//     }) async {
//   SharedPreferences.setMockInitialValues({});
//   final prefs = await SharedPreferences.getInstance();
//   final requests = <http.Request>[];
//   final client = MockClient((req) async {
//     requests.add(req);
//     return handler(req, requests.length);
//   });
//   final clock = ClockOffset(prefs, deviceNow: deviceNow);
//   final api = CourierApi(client: client, onServerTime: clock.noteServerTime);
//   final c = CourierController(
//       api: api,
//       outbox: Outbox(prefs),
//       clock: clock,
//       retryEvery: const Duration(hours: 1));
//   return Rig(c, requests, prefs);
// }
//
// http.Response ok() => http.Response(
//     '{"id":7,"status":"delivered","deliveredAt":"x","receivedAt":"x"}', 200);
//
// void main() {
//   group('marking a delivery delivered', () {
//     test('a wrong cash amount is refused with a clear message and nothing is sent',
//             () async {
//           final r = await rig((_, __) async => ok());
//           final res = await r.controller.submitDelivered(cashDelivery(), '35');
//           expect(res.status, SubmitStatus.refused);
//           expect(res.message, contains('£35.00'));
//           expect(res.message, contains('£40.00'));
//           expect(r.requests, isEmpty);
//           expect(r.controller.outbox.items, isEmpty);
//         });
//
//     test('rubbish or empty cash is refused, not guessed', () async {
//       final r = await rig((_, __) async => ok());
//       for (final bad in ['', 'abc', '40.505', '-5']) {
//         final res = await r.controller.submitDelivered(cashDelivery(), bad);
//         expect(res.status, SubmitStatus.refused, reason: 'input "$bad"');
//       }
//       expect(r.requests, isEmpty);
//     });
//
//     test('the exact cash is sent once, with an Idempotency-Key and deliveredAt',
//             () async {
//           final r = await rig((_, __) async => ok());
//           final res = await r.controller.submitDelivered(cashDelivery(amount: '147.50'), '147.5');
//           expect(res.status, SubmitStatus.sent);
//           expect(r.requests, hasLength(1));
//           expect(r.requests[0].url.path, '/deliveries/7/complete');
//           expect(r.requests[0].headers['Idempotency-Key'], isNotEmpty);
//           expect(r.body(0)['cashCollected'], 147.5);
//           expect(r.body(0)['deliveredAt'], endsWith('Z'));
//           expect(r.controller.outbox.items, isEmpty);
//         });
//
//     test('a paid delivery needs no cash and sends 0', () async {
//       final r = await rig((_, __) async => ok());
//       final res = await r.controller.submitDelivered(paidDelivery(), '');
//       expect(res.status, SubmitStatus.sent);
//       expect(r.body(0)['cashCollected'], 0);
//     });
//
//     test('a double tap sends exactly one request', () async {
//       final gate = Completer<http.Response>();
//       final r = await rig((_, __) => gate.future);
//       final d = cashDelivery();
//       final first = r.controller.submitDelivered(d, '40');
//       final second = r.controller.submitDelivered(d, '40');
//       final third = r.controller.submitDelivered(d, '40');
//       expect((await second).status, SubmitStatus.duplicate);
//       expect((await third).status, SubmitStatus.duplicate);
//       await Future<void>.delayed(const Duration(milliseconds: 10));
//       gate.complete(ok());
//       expect((await first).status, SubmitStatus.sent);
//       expect(r.requests, hasLength(1));
//     });
//
//     test('no signal: delivery is kept on the phone and retried with the SAME key',
//             () async {
//           final r = await rig((_, n) async {
//             if (n == 1) throw TimeoutException('no answer');
//             return ok();
//           });
//           final res = await r.controller.submitDelivered(cashDelivery(), '40');
//           expect(res.status, SubmitStatus.queued);
//           // It survives an app restart: a fresh Outbox over the same storage sees it.
//           expect(Outbox(r.prefs).items.keys, [7]);
//
//           await r.controller.flush();
//           expect(r.requests, hasLength(2));
//           expect(r.requests[1].headers['Idempotency-Key'],
//               r.requests[0].headers['Idempotency-Key']);
//           expect(r.controller.outbox.items, isEmpty);
//         });
//
//     test('503 and 429 are retried later, not shown as failures', () async {
//       for (final code in [503, 429]) {
//         final r = await rig((_, __) async => http.Response('{"code":"x"}', code));
//         final res = await r.controller.submitDelivered(cashDelivery(), '40');
//         expect(res.status, SubmitStatus.queued, reason: 'status $code');
//         expect(r.controller.outbox.items, hasLength(1));
//       }
//     });
//
//     test('one stuck delivery does not hold up the ones behind it', () async {
//       var failAll = true;
//       final r = await rig((req, _) async {
//         if (failAll || req.url.path.contains('/deliveries/1/')) {
//           return http.Response('{}', 503);
//         }
//         return ok();
//       });
//       for (final id in [1, 2, 3]) {
//         await r.controller
//             .submitDelivered(Delivery.fromJson(row(id, mode: 'paid')), '');
//       }
//       expect(r.controller.outbox.items.keys.toSet(), {1, 2, 3});
//       failAll = false;
//       await r.controller.flush();
//       expect(r.controller.outbox.items.keys.toList(), [1]);
//     });
//
//     test('in a dead zone a flush stops after two failures instead of hammering',
//             () async {
//           final r = await rig((_, __) async => http.Response('{}', 503));
//           for (final id in [1, 2, 3, 4]) {
//             await r.controller
//                 .submitDelivered(Delivery.fromJson(row(id, mode: 'paid')), '');
//           }
//           r.requests.clear();
//           await r.controller.flush();
//           expect(r.requests, hasLength(2));
//           expect(r.controller.outbox.items, hasLength(4)); // nothing lost
//         });
//
//     test('409 already_delivered means an earlier try got through: success',
//             () async {
//           final r = await rig((_, __) async =>
//               http.Response('{"code":"already_delivered","deliveredAt":"x"}', 409));
//           final res = await r.controller.submitDelivered(cashDelivery(), '40');
//           expect(res.status, SubmitStatus.sent);
//           expect(r.controller.outbox.items, isEmpty);
//         });
//
//     test('409 reassigned is kept for the office, never silently dropped',
//             () async {
//           final r = await rig((_, __) async =>
//               http.Response('{"code":"reassigned","message":"x"}', 409));
//           final res = await r.controller.submitDelivered(cashDelivery(), '40');
//           expect(res.status, SubmitStatus.refused);
//           expect(r.controller.attention, hasLength(1));
//           expect(r.controller.outbox.items[7]!.needsAttention, isTrue);
//         });
//
//     test('server 422 cash_mismatch: nothing recorded, courier told the amount',
//             () async {
//           final r = await rig((_, __) async =>
//               http.Response('{"code":"cash_mismatch","expected":42.5}', 422));
//           final d = cashDelivery();
//           r.controller.deliveries = [d];
//           final res = await r.controller.submitDelivered(d, '40');
//           expect(res.status, SubmitStatus.refused);
//           expect(res.message, contains('£42.50'));
//           expect(r.controller.outbox.items, isEmpty);
//           expect(r.controller.byId(7)!.cashDuePence, 4250);
//         });
//
//     test('deliveredAt is corrected when the phone clock is wrong', () async {
//       final r = await rig((_, __) async => ok(),
//           deviceNow: () => DateTime.utc(2030, 1, 1, 12));
//       // The server says it is 2 Dec 2026, 12:00, at the moment the phone says 2030.
//       r.controller.clock.noteServerTime(DateTime.utc(2026, 12, 2, 12));
//       await r.controller.submitDelivered(paidDelivery(), '');
//       expect(r.body(0)['deliveredAt'], '2026-12-02T12:00:00.000Z');
//     });
//   });
//
//   group('money', () {
//     test('parses what the API and couriers send, exactly', () {
//       expect(parsePence(40), 4000);
//       expect(parsePence(147.5), 14750);
//       expect(parsePence('110.00'), 11000);
//       expect(parsePence('40.5'), 4050);
//       expect(parsePence('£40.50'), 4050);
//       expect(parsePence(0), 0);
//     });
//     test('rejects what it cannot read instead of guessing', () {
//       for (final bad in ['', 'abc', '40.505', '-5', '1,000', null]) {
//         expect(parsePence(bad), isNull, reason: '$bad');
//       }
//     });
//     test('formats pence', () {
//       expect(formatPence(4050), '£40.50');
//       expect(formatPence(5), '£0.05');
//     });
//   });
//
//   group('the list', () {
//     test('loads all pages, copes with string amounts, skips one bad row', () async {
//       http.Response page(int from, int to, int? next, {List<Map<String, dynamic>> extra = const []}) =>
//           http.Response(
//               jsonEncode({
//                 'items': [
//                   for (var i = from; i <= to; i++)
//                     row(i, amount: i > 30 ? '110.00' : 40),
//                   ...extra,
//                 ],
//                 'next': next,
//               }),
//               200);
//       final r = await rig((req, _) async {
//         final after = req.url.queryParameters['after'];
//         if (after == null) return page(1, 25, 25);
//         if (after == '25') return page(26, 50, 50);
//         return page(51, 59, null, extra: [row(60, amount: 'abc')]);
//       });
//       await r.controller.load();
//       expect(r.controller.loadState, LoadState.ready);
//       expect(r.controller.deliveries, hasLength(59));
//       expect(r.controller.skipped, 1);
//       expect(r.requests.map((q) => q.url.queryParameters['limit']).toSet(), {'25'});
//     });
//
//     test('all 60 deliveries are listed: 25 + 25 + 10, following next', () async {
//       final r = await rig((req, _) async {
//         final after = int.tryParse(req.url.queryParameters['after'] ?? '') ?? 0;
//         final last = after + 25 > 60 ? 60 : after + 25;
//         return http.Response(
//             jsonEncode({
//               'items': [
//                 for (var i = after + 1; i <= last; i++)
//                   row(i, amount: i > 30 ? '110.00' : 40),
//               ],
//               'next': last < 60 ? last : null,
//             }),
//             200);
//       });
//       await r.controller.load();
//       expect(r.controller.deliveries, hasLength(60));
//       expect(r.controller.deliveries.map((d) => d.id).toSet(), hasLength(60));
//       expect(r.controller.skipped, 0);
//       expect(r.requests.map((q) => q.url.queryParameters['after']),
//           [null, '25', '50']);
//     });
//
//     test('a failed refresh keeps the list we already have', () async {
//       var fail = false;
//       final r = await rig((_, __) async {
//         if (fail) throw const SocketException('offline');
//         return http.Response(jsonEncode({'items': [row(1)], 'next': null}), 200);
//       });
//       await r.controller.load();
//       fail = true;
//       await r.controller.load();
//       expect(r.controller.deliveries, hasLength(1));
//       expect(r.controller.staleNotice, isNotNull);
//       expect(r.controller.loadState, LoadState.ready);
//     });
//
//     test('the sample file from the platform parses completely', () {
//       final json = jsonDecode(File('test/deliveries.json').readAsStringSync())
//       as Map<String, dynamic>;
//       final list = json['deliveries'] as List;
//       final parsed = [for (final j in list) Delivery.fromJson(j as Map<String, dynamic>)];
//       expect(parsed, hasLength(60));
//     });
//   });
// }