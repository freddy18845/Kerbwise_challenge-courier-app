import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';

import '../../constant.dart';

class StatCard extends StatelessWidget {
  const StatCard({
    required this.icon,
    required this.value,
    required this.label,
    required this.footIcon,
    required this.footText,
    required this.onArrow,
  });
  final IconData icon;
  final String value;
  final String label;
  final IconData footIcon;
  final String footText;
  final VoidCallback onArrow;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(28),
        boxShadow: const [
          BoxShadow(color: Color(0x0F000000), blurRadius: 12, offset: Offset(0, 4))
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            CircleAvatar(
                radius: 24,
                backgroundColor: chip,
                child: Icon(icon, color: ink)),
            const Spacer(),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: line)),
              child: const Text('Today',
                  style: TextStyle(fontSize: 13, color: ink)),
            ),
          ]),
          const SizedBox(height: 20),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(value,
                style: const TextStyle(
                    fontSize: 36, fontWeight: FontWeight.w600, color: ink)),
          ),
          const SizedBox(height: 2),
          Text(label, style: const TextStyle(color: muted, fontSize: 15)),
          const Spacer(),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.fromLTRB(10, 6, 6, 6),
            decoration: BoxDecoration(
                color: chip, borderRadius: BorderRadius.circular(24)),
            child: Row(children: [
              Icon(footIcon, size: 16, color: Colors.green.shade700),
              const SizedBox(width: 6),
              Expanded(
                child: Text(footText,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 12, color: ink)),
              ),
              const SizedBox(width: 4),
              Material(
                color: Colors.white,
                shape: const CircleBorder(),
                child: InkWell(
                  customBorder: const CircleBorder(),
                  onTap: onArrow,
                  child: const SizedBox(
                      width: 36,
                      height: 36,
                      child: Icon(Icons.north_east, size: 18, color: ink)),
                ),
              ),
            ]),
          ),
        ],
      ),
    );
  }
}