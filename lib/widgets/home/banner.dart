import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class MyBanner extends StatelessWidget {
  const MyBanner(this.icon, this.text, this.color, {this.action});
  final IconData icon;
  final String text;
  final Color color;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Card(
    color: color,
    elevation: 0,
    margin: const EdgeInsets.symmetric(vertical: 4),
    child: Padding(
      padding: const EdgeInsets.all(12),
      child: Row(children: [
        Icon(icon),
        const SizedBox(width: 12),
        Expanded(child: Text(text)),
        if (action != null) action!,
      ]),
    ),
  );
}