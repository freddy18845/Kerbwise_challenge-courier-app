import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/controller.dart';

import 'banner.dart';
class BannerData {
  const BannerData(this.stale, this.skipped, this.waiting, this.attentionKey);
  final String? stale;
  final int skipped;
  final int waiting;
  final String attentionKey;

  @override
  bool operator ==(Object other) =>
      other is BannerData &&
          other.stale == stale &&
          other.skipped == skipped &&
          other.waiting == waiting &&
          other.attentionKey == attentionKey;

  @override
  int get hashCode => Object.hash(stale, skipped, waiting, attentionKey);
}

class Banners extends StatelessWidget {
  const Banners();

  @override
  Widget build(BuildContext context) {
    return Selector<CourierController, BannerData>(
      selector: (_, c) => BannerData(
        c.staleNotice,
        c.skipped,
        c.waitingCount,
        c.attention.map((p) => '${p.deliveryId}:${p.problem}').join('|'),
      ),
      builder: (context, b, _) {
        final c = context.read<CourierController>();
        final banners = <Widget>[
          if (b.stale != null)
            MyBanner(Icons.signal_wifi_off, b.stale!, Colors.grey.shade300),
          if (b.skipped > 0)
            MyBanner(
                Icons.warning_amber,
                '${b.skipped} delivery(ies) could not be shown. Call the office.',
                Colors.amber.shade200),
          if (b.waiting > 0)
            MyBanner(
                Icons.schedule,
                '${b.waiting} delivered, waiting to send. '
                    'They will go by themselves when you have signal.',
                Colors.blue.shade100),
          for (final p in c.attention)
            MyBanner(
              Icons.error_outline,
              'Delivery ${p.deliveryId}: ${p.problem}',
              Colors.red.shade100,
              action: TextButton(
                  onPressed: () => c.dismiss(p.deliveryId),
                  child: const Text('OK')),
            ),
        ];
        if (banners.isEmpty) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Column(mainAxisSize: MainAxisSize.min, children: banners),
        );
      },
    );
  }
}