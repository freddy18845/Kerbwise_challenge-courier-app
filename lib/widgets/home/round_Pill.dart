import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

class RoundPill extends StatelessWidget {
  const RoundPill({super.key, required this.child, required this.onTap});
  final Widget child;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: Colors.white,
    shape: const StadiumBorder(),
    elevation: 0,
    child: InkWell(
      customBorder: const StadiumBorder(),
      onTap: onTap,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56, minWidth: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14),
          child: Center(widthFactor: 1, child: child),
        ),
      ),
    ),
  );
}