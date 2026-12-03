import 'package:courier/screens/ui.dart';
import 'package:flutter/cupertino.dart';

import 'models/delivery.dart';

const ink = kInk;
const muted = kMuted;
const paid= kPaid;
const line = kLine;
const chip = kChip;

const flexCustomer = 5;
const flexTime = 2;
const flexDue = 3;
const flexStatus = 3;


class IntroData {
  const IntroData(this.icon, this.title, this.text);
  final IconData icon;
  final String title;
  final String text;
}


String timeOf(Delivery d) {
  final t = d.scheduledAt.toLocal();
  return '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
}