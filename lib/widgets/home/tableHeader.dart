// Column widths, shared by the header and every row so they line up.
import 'package:courier/widgets/home/tapChip.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constant.dart';
import '../../services/controller.dart';
import '../../state/delivery_state.dart';



class TableHead extends StatelessWidget {
  const TableHead();

  @override
  Widget build(BuildContext context) {
    return Selector2<CourierController, DeliveryListState,
        (DeliveryTab, int, int)>(
      selector: (_, c, l) => (
      l.tab,
      l.filter(c.todo).length,
      l.filter(c.done).length,
      ),
      builder: (context, v, _) {
        final labelStyle = TextStyle(
            fontSize: 12, color: muted, fontWeight: FontWeight.w600);
        final list = context.read<DeliveryListState>();
        return Container(
          padding: const EdgeInsets.fromLTRB(16, 18, 16, 10),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
          ),
          child: Column(children: [
            Row(children: [
              TabChip(
                key: const Key('tab-todo'),
                label: 'To do',
                count: v.$2,
                selected: v.$1 == DeliveryTab.todo,
                onTap: () => list.setTab(DeliveryTab.todo),
              ),
              const SizedBox(width: 8),
              TabChip(
                key: const Key('tab-done'),
                label: 'Done',
                count: v.$3,
                selected: v.$1 == DeliveryTab.done,
                onTap: () => list.setTab(DeliveryTab.done),
              ),
            ]),
            const SizedBox(height: 14),
            Row(children: [
              Expanded(flex: flexCustomer, child: Text('CUSTOMER', style: labelStyle)),
               Expanded(flex: flexTime, child: Text('TIME', style: labelStyle)),
               Expanded(flex: flexDue, child: Text('DUE', style: labelStyle)),
               Expanded(flex: flexStatus, child: Text('STATUS', style: labelStyle)),
            ]),
          ]),
        );
      },
    );
  }
}