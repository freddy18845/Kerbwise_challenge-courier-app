import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../constant.dart';

class IntroPage extends StatelessWidget {
  const IntroPage(this.data);
  final IntroData data;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(data.icon, size: 88),
            const SizedBox(height: 24),
            Text(data.title,
                textAlign: TextAlign.center,
                style: t.headlineMedium?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 12),
            Text(data.text, textAlign: TextAlign.center, style: t.bodyLarge),
          ],
        ),
      ),
    );
  }
}