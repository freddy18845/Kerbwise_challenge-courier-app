import 'package:flutter/cupertino.dart';

import '../../constant.dart';

class MyTitle extends StatelessWidget {
  const MyTitle();
  @override
  Widget build(BuildContext context) => Text.rich(
    TextSpan(children: [
      TextSpan(text: "Today's Deliveries\n", style: TextStyle(color: ink)),
      TextSpan(text: 'Status Update.', style: TextStyle(color: muted)),
    ]),
    style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w600, height: 1.15),
  );
}