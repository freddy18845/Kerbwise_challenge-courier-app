import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constant.dart';
import '../../state/delivery_state.dart';

class SearchRow extends StatelessWidget {
  const SearchRow(
      {required this.controller, required this.onRefresh, required this.onClear});
  final TextEditingController controller;
  final Future<void> Function() onRefresh;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final searching =
    context.select<DeliveryListState, bool>((l) => l.isSearching);
    return Row(children: [
      Expanded(
          child:Material(
            type: MaterialType.transparency,
            child: TextField(
              controller: controller,
              onChanged: context.read<DeliveryListState>().setQuery,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: 'Find a customer, street or ID',
                hintStyle: const TextStyle(color: muted),
                prefixIcon: const Icon(Icons.search, color: ink),
                suffixIcon: searching
                    ? IconButton(
                    tooltip: 'Clear search',
                    icon: const Icon(Icons.clear),
                    onPressed: onClear)
                    : null,
                filled: true,
                fillColor: Colors.white,
                contentPadding: const EdgeInsets.symmetric(vertical: 18),
                border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(32),
                    borderSide: BorderSide.none),
              ),
            ),
          )),
      const SizedBox(width: 12),
      // The design's black round button. A barcode scanner needs a camera
      // package and an API that takes a code, so this refreshes instead.
      Material(
        color: ink,
        shape: const CircleBorder(),
        child: InkWell(
          key: const Key('refresh'),
          customBorder: const CircleBorder(),
          onTap: onRefresh,
          child: const SizedBox(
              width: 60,
              height: 60,
              child: Icon(Icons.refresh, color: Colors.white)),
        ),
      ),
    ]);
  }
}
