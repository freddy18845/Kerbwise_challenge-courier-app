import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../constant.dart';
import '../../services/controller.dart';
import 'alert.dart';

/// The bell: a red badge counts deliveries that need the office.
class Bell extends StatelessWidget {
  const Bell();
  @override
  Widget build(BuildContext context) {
    final n =
    context.select<CourierController, int>((c) => c.attention.length);
    return Stack(clipBehavior: Clip.none, children: [
      Material(
        color: Colors.white,
        shape: const CircleBorder(),
        child: InkWell(
          key: const Key('bell'),
          customBorder: const CircleBorder(),
          onTap: () => showModalBottomSheet<void>(
              context: context, builder: (_) => const AlertsSheet()),
          child: SizedBox(
              width: 56,
              height: 56,
              child: Icon(Icons.notifications_none, color: ink)),
        ),
      ),
      if (n > 0)
        Positioned(
          right: -2,
          top: -2,
          child: Container(
            key: const Key('bell-badge'),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
            decoration: BoxDecoration(
                color: Colors.red, borderRadius: BorderRadius.circular(10)),
            child: Text('$n',
                style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w700)),
          ),
        ),
    ]);
  }
}