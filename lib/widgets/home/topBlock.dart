
import 'package:courier/widgets/home/searchRow.dart';
import 'package:courier/widgets/home/tableHeader.dart';
import 'package:courier/widgets/home/title.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../constant.dart';
import 'banners.dart';
import 'header.dart';
import 'overview.dart';



class TopBlock extends StatelessWidget {
  const TopBlock({
    required this.search,
    required this.tableKey,
    required this.onRefresh,
    required this.onSignOut,
    required this.onSeeAll,
    required this.onClearSearch,
  });

  final TextEditingController search;
  final GlobalKey tableKey;
  final Future<void> Function() onRefresh;
  final VoidCallback onSignOut;
  final VoidCallback onSeeAll;
  final VoidCallback onClearSearch;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
          child: HeaderRow(onSignOut: onSignOut),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 24, 16, 0),
          child: MyTitle(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
          child: SearchRow(
              controller: search, onRefresh: onRefresh, onClear: onClearSearch),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 24, 8, 8),
          child: Row(children: [
            Expanded(
              child: Text('Delivery Overview',
                  style: Theme.of(context)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.w700, color: ink)),
            ),
            TextButton(
              onPressed: onSeeAll,
              child: Text('See all', style: TextStyle(color: muted)),
            ),
          ]),
        ),
        Overview(onArrow: onSeeAll),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: Banners(),
        ),
        Padding(
          key: tableKey,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: const TableHead(),
        ),
      ],
    );
  }
}