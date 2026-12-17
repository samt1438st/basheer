import 'package:flutter/material.dart';

import '../main.dart' show AppColors;
import '../models/donor.dart';

class StatusChip extends StatelessWidget {
  final DonorStatus status;
  const StatusChip(this.status, {super.key});

  @override
  Widget build(BuildContext context) {
    final (label, color) = switch (status) {
      DonorStatus.open => ('التقديم مفتوح', AppColors.open),
      DonorStatus.closed => ('التقديم مغلق', AppColors.closed),
      DonorStatus.unknown => ('لا يوجد إعلان', const Color(0xFF6B7280)),
    };
    return _Pill(label: label, color: color, dot: true);
  }
}

/// شارة العد التنازلي لإغلاق التقديم.
class DeadlineChip extends StatelessWidget {
  final int daysLeft;
  const DeadlineChip(this.daysLeft, {super.key});

  @override
  Widget build(BuildContext context) {
    final label = switch (daysLeft) {
      < 0 => 'انتهى الموعد',
      0 => 'يُغلق اليوم',
      1 => 'يُغلق غداً',
      2 => 'باقي يومان',
      <= 10 => 'باقي $daysLeft أيام',
      _ => 'باقي $daysLeft يوماً',
    };
    final color = daysLeft <= 3 ? AppColors.closed : const Color(0xFFB7791F);
    return _Pill(label: label, color: color, icon: Icons.schedule);
  }
}

class _Pill extends StatelessWidget {
  final String label;
  final Color color;
  final bool dot;
  final IconData? icon;
  const _Pill(
      {required this.label, required this.color, this.dot = false, this.icon});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (dot) Icon(Icons.circle, size: 8, color: color),
          if (icon != null) Icon(icon, size: 14, color: color),
          const SizedBox(width: 6),
          Text(label,
              style: TextStyle(
                  color: color, fontSize: 12, fontWeight: FontWeight.w700)),
        ]),
      );
}
