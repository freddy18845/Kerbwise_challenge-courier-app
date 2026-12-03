import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../services/controller.dart';
import '../state/delivery_state.dart';
import '../state/session_state.dart';

// The look, in one place.
const kBg = Color(0xFFF2F2F2);
const kInk = Color(0xFF111111);
const kMuted = Color(0xFF6B6B6B);
const kPaid = Color(0xFF1E7E48);
const kLine = Color(0xFFEDEDED);
const kChip = Color(0xFFF0F0F0);

/// Never sign out with deliveries still on the phone that the office has not
/// confirmed: the courier would lose sight of them.
void trySignOut(BuildContext context) {
  final c = context.read<CourierController>();
  if (c.waitingCount > 0 || c.attention.isNotEmpty) {
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
        content: Text('Some deliveries have not been sent or need the office. '
            'Sign out once that is sorted.')));
    return;
  }
  context.read<SessionState>().signOut();
}

/// Grows a paged list by one page when the courier scrolls near its end.
/// Returns false so the notification keeps travelling.
bool loadMoreOnScroll(
    ScrollNotification n, DeliveryListState list, DeliveryTab tab, int total) {
  if (n.depth != 0 || n.metrics.extentAfter > 300) return false;
  if (list.remaining(tab, total) == 0) return false;
  // Not during layout: grow right after this event. `from` makes a second
  // event in the same frame do nothing, so one scroll adds one page.
  final from = list.visibleCount(tab);
  Future.microtask(() => list.showMore(tab, from: from));
  return false;
}

/// A centred message with one button (loading failed, nothing to show).
class StatusMessage extends StatelessWidget {
  const StatusMessage({
    super.key,
    required this.icon,
    required this.title,
    required this.text,
    required this.button,
    required this.onPressed,
  });
  final IconData icon;
  final String title, text, button;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(28),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 56),
        const SizedBox(height: 16),
        Text(title,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 8),
        Text(text, textAlign: TextAlign.center),
        const SizedBox(height: 24),
        FilledButton(onPressed: onPressed, child: Text(button)),
      ]),
    ),
  );
}

/// The bottom of a paged white card: the paginator, or just a rounded end.
class CardFoot extends StatelessWidget {
  const CardFoot({
    super.key,
    required this.shown,
    required this.total,
    required this.pageSize,
    required this.onMore,
  });
  final int shown;
  final int total;
  final int pageSize;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final paged = total > pageSize;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Container(
        // Rounded corners and a one-sided border cannot share a BoxDecoration,
        // so the divider is its own 1 px line.
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        ),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Container(height: 1, color: kLine),
          Padding(
            padding:
            EdgeInsets.fromLTRB(16, paged ? 12 : 8, 16, paged ? 16 : 12),
            child: paged
                ? PageFooter(
              shown: shown,
              total: total,
              next: (total - shown) < pageSize ? (total - shown) : pageSize,
              onMore: onMore,
            )
                : const SizedBox.shrink(),
          ),
        ]),
      ),
    );
  }
}

/// The paginator: how far through the list you are, and what to do next.
class PageFooter extends StatelessWidget {
  const PageFooter({
    super.key,
    required this.shown,
    required this.total,
    required this.next,
    required this.onMore,
  });
  final int shown;
  final int total;
  final int next;
  final VoidCallback onMore;

  @override
  Widget build(BuildContext context) {
    final allShown = shown >= total;
    const status = TextStyle(fontWeight: FontWeight.w600, color: kInk);
    return Column(children: [
      ClipRRect(
        borderRadius: BorderRadius.circular(4),
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(end: total == 0 ? 0 : shown / total),
          duration: const Duration(milliseconds: 300),
          builder: (context, v, _) => LinearProgressIndicator(
              value: v, minHeight: 6, color: kInk, backgroundColor: kChip),
        ),
      ),
      const SizedBox(height: 12),
      if (allShown)
        Row(mainAxisAlignment: MainAxisAlignment.center, children: [
          const Icon(Icons.check_circle_outline, size: 18),
          const SizedBox(width: 8),
          Text("That's all $total deliveries",
              key: const Key('page-status'), style: status),
        ])
      else ...[
        Text('Showing $shown of $total',
            key: const Key('page-status'), style: status),
        const SizedBox(height: 12),
        FilledButton(
          key: const Key('show-more'),
          style: FilledButton.styleFrom(
              backgroundColor: kInk, foregroundColor: Colors.white),
          onPressed: onMore,
          child: Text('Show $next more'),
        ),
      ],
    ]);
  }
}