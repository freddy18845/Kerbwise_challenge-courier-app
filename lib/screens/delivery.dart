import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../models/delivery.dart';
import '../services/controller.dart';
import '../services/money.dart';
import '../widgets/delivery/deliveredSheet.dart';
import '../widgets/delivery/status.dart';

class DeliveryPage extends StatefulWidget {
  const DeliveryPage({super.key, required this.deliveryId});
  final int deliveryId;

  @override
  State<DeliveryPage> createState() => _DeliveryPageState();
}

class _DeliveryPageState extends State<DeliveryPage> {
  @override
  void initState() {
    super.initState();
    // notes; fine if it fails
    context.read<CourierController>().loadDetail(widget.deliveryId);
  }

  Future<void> call(Delivery d) async {
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    try {
      ok = await launchUrl(Uri(scheme: 'tel', path: d.phone));
    } catch (_) {}
    if (!ok) {
      messenger.showSnackBar(SnackBar(
          content: Text("Couldn't open the phone. The number is ${d.phone}.")));
    }
  }

  Future<void> markDelivered(Delivery d) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final r = await showModalBottomSheet<SubmitResult>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DeliveredSheet(delivery: d),
    );
    if (r == null) return;
    messenger.showSnackBar(SnackBar(content: Text(r.message)));
    if (r.accepted) navigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return Selector<CourierController, DetailData>(
      selector: (_, c) => DetailData(
        c.byId(widget.deliveryId),
        c.isWaiting(widget.deliveryId),
        c.problemFor(widget.deliveryId),
      ),
      builder: (context, v, _) {
        final d = v.delivery;
        if (d == null) {
          return Scaffold(
              appBar: AppBar(),
              body: const Center(child: Text('This delivery is not on your list.')));
        }
        final waiting = v.waiting;
        final problem = v.problem;
        final done = d.isDelivered;
        final t = Theme.of(context).textTheme;
        return Scaffold(
          appBar: AppBar(title: Text('Delivery ${d.id}')),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(d.customerName,
                    style: t.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Text(d.line1, style: t.titleLarge),
                Text(d.area, style: t.titleMedium),
                if (d.landmark != null) ...[
                  const SizedBox(height: 4),
                  Text('Landmark: ${d.landmark}'),
                ],
                const SizedBox(height: 4),
                Text('${d.items} item${d.items == 1 ? '' : 's'}'),
                const SizedBox(height: 16),
                Card(
                  color: d.isCash ? Colors.amber.shade100 : Colors.green.shade100,
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text(
                      d.isCash
                          ? 'Collect ${formatPence(d.cashDuePence)} in cash'
                          : 'Paid online. No cash to collect.',
                      style: t.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                    ),
                  ),
                ),
                if (d.notes.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text('Notes', style: t.titleSmall),
                  Text(d.notes),
                ],
                const SizedBox(height: 16),
                if (d.phone.isEmpty)
                  const Status(Icons.phone_disabled,
                      'No phone number for this customer. Call the office.')
                else
                  OutlinedButton.icon(
                    onPressed: () => call(d),
                    icon: const Icon(Icons.call),
                    label: Text('Call ${d.customerName}'),
                  ),
                const SizedBox(height: 12),
                if (done)
                  const Status(Icons.check_circle, 'Delivered')
                else if (waiting)
                  const Status(Icons.schedule,
                      'Delivered. Saved on this phone, waiting to send.')
                else ...[
                    if (problem != null) Status(Icons.error_outline, problem),
                    FilledButton(
                      onPressed: problem != null ? null : () => markDelivered(d),
                      child: const Text('Delivered'),
                    ),
                  ],
              ],
            ),
          ),
        );
      },
    );
  }
}



