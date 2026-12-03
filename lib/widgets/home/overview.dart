import 'package:courier/widgets/home/startCard.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../services/controller.dart';
import '../../services/money.dart';

class Overview extends StatelessWidget {
  const Overview({required this.onArrow});
  final VoidCallback onArrow;

  @override
  Widget build(BuildContext context) {
    return Selector<CourierController, DeliveryStats>(
      selector: (_, c) => c.stats,
      builder: (context, s, _) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        child: IntrinsicHeight(
          child: Row(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Expanded(
              child: StatCard(
                icon: Icons.inventory_2_outlined,
                value: '${s.total}',
                label: "Today's Deliveries",
                footIcon: Icons.check_circle,
                footText: '${s.done} done · ${s.todo} to do',
                onArrow: onArrow,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: StatCard(
                icon: Icons.currency_pound,
                value: formatPounds(s.cashToCollectPence),
                label: 'Cash to collect',
                footIcon: Icons.payments_outlined,
                footText: 'of ${formatPounds(s.cashTotalPence)} cash today',
                onArrow: onArrow,
              ),
            ),
          ]),
        ),
      ),
    );
  }
}