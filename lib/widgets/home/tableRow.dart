import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../constant.dart';
import '../../models/delivery.dart';
import '../../screens/delivery.dart';
import '../../services/controller.dart';
import '../../services/money.dart';

class MyTableRow extends StatelessWidget {
  const MyTableRow(this.c, this.d, {super.key});
  final CourierController c;
  final Delivery d;

  @override
  Widget build(BuildContext context) {
    final waiting = c.isWaiting(d.id);
    final problem = c.problemFor(d.id);
    final (String label, Color color) = d.isDelivered
        ? ('Done', Colors.green.shade100)
        : waiting
        ? ('Sending', Colors.blue.shade100)
        : problem != null
        ? ('Office', Colors.red.shade100)
        : ('To do', chip);
    final due = d.isCash ? formatPence(d.cashDuePence) : 'Paid';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Material(
        color: Colors.white,
        child: InkWell(
          onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => DeliveryPage(deliveryId: d.id))),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: const BoxDecoration(
                border: Border(top: BorderSide(color: line))),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Expanded(
                flex: flexCustomer,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(d.customerName,
                        style: const TextStyle(
                            fontWeight: FontWeight.w700, color: ink)),
                    const SizedBox(height: 2),
                    Text('${d.line1}, ${d.area}',
                        style: const TextStyle(fontSize: 12, color: muted)),
                  ],
                ),
              ),
              Expanded(flex: flexTime, child: Text(timeOf(d))),
              Expanded(
                  flex: flexDue,
                  child: Text(due,
                      style: TextStyle(
                          fontWeight: d.isCash ? FontWeight.w700 : FontWeight.w400,
                          color: d.isCash ? ink : paid))),
              Expanded(
                flex: flexStatus,
                child: Align(
                  alignment: Alignment.topLeft,
                  child: Container(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                        color: color, borderRadius: BorderRadius.circular(12)),
                    child: Text(label,
                        style: const TextStyle(
                            fontSize: 12, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}