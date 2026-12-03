import 'dart:ui';
import 'package:courier/widgets/home/round_Pill.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../constant.dart';
import '../../state/session_state.dart';
import 'bell.dart';


class HeaderRow extends StatelessWidget {
  const HeaderRow({required this.onSignOut});
  final VoidCallback onSignOut;

  (String, IconData) _greeting() {
    final h = DateTime.now().hour;
    if (h < 12) return ('Good Morning', Icons.wb_sunny_outlined);
    if (h < 18) return ('Good Afternoon', Icons.wb_sunny);
    return ('Good Evening', Icons.nights_stay_outlined);
  }

  @override
  Widget build(BuildContext context) {
    final name = context.select<SessionState, String?>((s) => s.name) ?? '';
    final (hello, icon) = _greeting();
    final initial = name.isEmpty ? '?' : name.characters.first.toUpperCase();
    return Row(children: [
      CircleAvatar(
        radius: 30,
        backgroundColor: ink,
        child: Text(initial,
            style: const TextStyle(
                color: Colors.white, fontSize: 26, fontWeight: FontWeight.w700)),
      ),
      const SizedBox(width: 12),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, size: 18, color: muted),
              const SizedBox(width: 6),
              Flexible(
                  child: Text(hello,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(color: muted, fontSize: 16))),
            ]),
            Text('$name 👋',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                    fontSize: 28, fontWeight: FontWeight.w700, color: ink)),
          ],
        ),
      ),
      const SizedBox(width: 8),
      RoundPill(
        key: const Key('sign-out'),
        onTap: onSignOut,
        child: const Text('Sign out',
            style: TextStyle(fontWeight: FontWeight.w600, color: ink)),
      ),
      const SizedBox(width: 8),
      const Bell(),
    ]);
  }
}