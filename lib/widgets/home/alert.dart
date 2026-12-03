import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constant.dart';
import '../../services/controller.dart';

class AlertsSheet extends StatelessWidget {
  const AlertsSheet();

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Consumer<CourierController>(
        builder: (context, c, _) {
          final items = c.attention;
          final waiting = c.waitingCount;
          return Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Needs attention',
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 12),
                if (items.isEmpty && waiting == 0)
                  Text('Nothing needs attention.',
                      style: TextStyle(color: muted)),
                if (waiting > 0)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Text(
                        '$waiting delivered, waiting to send. They will go by themselves when you have signal.'),
                  ),
                for (final p in items)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.error_outline, color: Colors.red),
                    title: Text('Delivery ${p.deliveryId}'),
                    subtitle: Text(p.problem ?? ''),
                    trailing: TextButton(
                        onPressed: () => c.dismiss(p.deliveryId),
                        child: const Text('OK')),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}