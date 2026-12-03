import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../constant.dart';

/// A "To do (56)" / "Done (4)" switch for the table.
class TabChip extends StatelessWidget {
  const TabChip({
    super.key,
    required this.label,
    required this.count,
    required this.selected,
    required this.onTap,
  });
  final String label;
  final int count;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? ink : chip,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            child: Text('$label  $count',
                style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: selected ? Colors.white : ink)),
          ),
        ),
      ),
    );
  }
}