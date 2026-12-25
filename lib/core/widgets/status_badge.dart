import 'package:flutter/material.dart';

/// Semantic pill badge for status labels (Pending, Approved, Rejected, Active, Expired).
class StatusBadge extends StatelessWidget {
  const StatusBadge({
    super.key,
    required this.label,
    required this.color,
    this.icon,
  });

  final String label;
  final Color color;
  final IconData? icon;

  factory StatusBadge.pending() => const StatusBadge(
        label: 'Under Review',
        color: Color(0xFFD97706),
        icon: Icons.schedule_rounded,
      );

  factory StatusBadge.approved() => const StatusBadge(
        label: 'Shortlisted',
        color: Color(0xFF059669),
        icon: Icons.check_circle_rounded,
      );

  factory StatusBadge.rejected() => const StatusBadge(
        label: 'Not Selected',
        color: Color(0xFFDC2626),
        icon: Icons.cancel_rounded,
      );

  factory StatusBadge.active(String text) => StatusBadge(
        label: text,
        color: const Color(0xFF059669),
        icon: Icons.bolt_rounded,
      );

  factory StatusBadge.expired() => const StatusBadge(
        label: 'Expired',
        color: Color(0xFF64748B),
        icon: Icons.event_busy_rounded,
      );

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: color,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}
