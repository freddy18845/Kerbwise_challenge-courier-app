import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../constant.dart';
import '../enum/loadState.dart';
import '../services/controller.dart';
import '../state/delivery_state.dart';
import '../widgets/home/emptyRow.dart';
import '../widgets/home/tableRow.dart';
import '../widgets/home/topBlock.dart';
import 'ui.dart';



class DeliveriesPage extends StatefulWidget {
  const DeliveriesPage({super.key});

  @override
  State<DeliveriesPage> createState() => _DeliveriesPageState();
}

/// The Home tab: greeting, search, overview cards, then a table of
/// deliveries. It holds only what must live in a widget (controllers, the
/// lifecycle hook). The top block is built once and its small parts listen to
/// just what they show, so typing or a background retry rebuilds only what
/// changed. The table rows are built lazily, 25 at a time.
class _DeliveriesPageState extends State<DeliveriesPage>
    with WidgetsBindingObserver {
  // Restored from the list state, so the box matches the filter if the courier
  // went to another tab and came back.
  late final TextEditingController _search;
  final ScrollController _scroll = ScrollController();
  final ValueNotifier<bool> _showTop = ValueNotifier<bool>(false);
  final GlobalKey _tableKey = GlobalKey();

  // Built once. Same widget object each time, so Flutter does not rebuild it
  // when the table below changes.
  late final Widget _top = TopBlock(
    search: _search,
    tableKey: _tableKey,
    onRefresh: _refresh,
    onSignOut: () => trySignOut(context),
    onSeeAll: _scrollToTable,
    onClearSearch: _clearSearch,
  );

  @override
  void initState() {
    super.initState();
    _search =
        TextEditingController(text: context.read<DeliveryListState>().query);
    WidgetsBinding.instance.addObserver(this);
    _scroll.addListener(() {
      final far = _scroll.hasClients && _scroll.offset > 600;
      if (far != _showTop.value) _showTop.value = far;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _search.dispose();
    _scroll.dispose();
    _showTop.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Back from the lift or the Overground: refresh and send anything waiting.
    // Paging is not reset, so the courier keeps their place.
    if (state == AppLifecycleState.resumed) _refresh();
  }

  Future<void> _refresh() => context.read<CourierController>().load();

  void _clearSearch() {
    _search.clear();
    context.read<DeliveryListState>().clearSearch();
  }

  void _scrollToTable() {
    final ctx = _tableKey.currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(ctx,
          duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
  }

  void _toTop() => _scroll.animateTo(0,
      duration: const Duration(milliseconds: 300), curve: Curves.easeOut);

  @override
  Widget build(BuildContext context) {
    return Selector<CourierController, (LoadState, bool)>(
      selector: (_, c) => (c.loadState, c.deliveries.isNotEmpty),
      builder: (context, f, _) => Scaffold(
        backgroundColor: const Color(0xFFF5F5F3), // or kBg from ui.dart
        body: SafeArea(
          child: content(f.$1, f.$2),
        ),
      ),
    );
  }

  Widget content(LoadState state, bool hasAny) {
    switch (state) {
      case LoadState.loading:
        return const Center(
            child: CircularProgressIndicator(semanticsLabel: 'Loading deliveries'));
      case LoadState.failed:
        return Consumer<CourierController>(
          builder: (context, c, _) => StatusMessage(
            icon: Icons.signal_wifi_off,
            title: "Couldn't load your deliveries",
            text: '${c.error ?? 'Check your signal and try again.'}'
                '${c.waitingCount > 0 ? '\n\n${c.waitingCount} delivered, saved on this phone. They will send when you have signal.' : ''}',
            button: 'Try again',
            onPressed: _refresh,
          ),
        );
      case LoadState.ready:
        if (!hasAny) {
          return StatusMessage(
            icon: Icons.inbox_outlined,
            title: 'No deliveries today',
            text: 'Nothing has been given to you yet.',
            button: 'Check again',
            onPressed: _refresh,
          );
        }
        return Stack(children: [
          list(),
          Positioned(
            right: 16,
            bottom: 96,
            child: ValueListenableBuilder<bool>(
              valueListenable: _showTop,
              builder: (context, show, _) => AnimatedSwitcher(
                duration: const Duration(milliseconds: 150),
                child: show
                    ? FloatingActionButton.small(
                  key: const Key('to-top'),
                  tooltip: 'Back to top',
                  backgroundColor: Colors.white,
                  foregroundColor: ink,
                  onPressed: _toTop,
                  child: const Icon(Icons.keyboard_arrow_up),
                )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ]);
    }
  }

  Widget list() {
    return Consumer2<CourierController, DeliveryListState>(
      builder: (context, c, list, _) {
        final tab = list.tab;
        final filtered = list.filter(tab == DeliveryTab.todo ? c.todo : c.done);
        final shown = list.visible(tab, filtered);
        final total = filtered.length;
        final bodyCount = shown.isEmpty ? 1 : shown.length;
        // 0 = top block, 1..bodyCount = table rows, last = table footer.
        return RefreshIndicator(
          onRefresh: _refresh,
          child: NotificationListener<ScrollNotification>(
            onNotification: (n) => loadMoreOnScroll(n, list, tab, total),
            child: ListView.builder(
              key: const PageStorageKey<String>('home-list'),
              controller: _scroll,
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.only(bottom: 120),
              itemCount: bodyCount + 2,
              itemBuilder: (context, i) {
                if (i == 0) return _top;
                if (i == bodyCount + 1) {
                  return CardFoot(
                    shown: shown.length,
                    total: total,
                    pageSize: list.pageSize,
                    onMore: () => list.showMore(tab),
                  );
                }
                if (shown.isEmpty) {
                  return EmptyRow(
                    searching: list.isSearching,
                    isTodo: tab == DeliveryTab.todo,
                    query: list.query,
                    onClear: _clearSearch,
                  );
                }
                final d = shown[i - 1];
                return MyTableRow(c, d, key: ValueKey(d.id));
              },
            ),
          ),
        );
      },
    );
  }
}


















