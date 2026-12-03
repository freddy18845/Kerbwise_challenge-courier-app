import 'dart:ui';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../constant.dart';

class EmptyRow extends StatelessWidget {
  const EmptyRow({
    required this.searching,
    required this.isTodo,
    required this.query,
    required this.onClear,
  });
  final bool searching;
  final bool isTodo;
  final String query;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        color: Colors.white,
        padding: const EdgeInsets.fromLTRB(24, 32, 24, 16),
        child: Column(children: [
          Icon(
              searching
                  ? Icons.search_off
                  : isTodo
                  ? Icons.check_circle_outline
                  : Icons.local_shipping_outlined,
              size: 48,
              color: muted),
          const SizedBox(height: 12),
          Text(
              searching
                  ? 'No matching deliveries'
                  : isTodo
                  ? 'All caught up'
                  : 'Nothing delivered yet',
              style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text(
              searching
                  ? 'No "${isTodo ? 'To do' : 'Done'}" deliveries match "$query".'
                  : isTodo
                  ? 'No remaining deliveries to do.'
                  : 'Completed deliveries will show up here.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: muted)),
          if (searching) ...[
            const SizedBox(height: 12),
            TextButton(onPressed: onClear, child: const Text('Clear search')),
          ],
        ]),
      ),
    );
  }
}