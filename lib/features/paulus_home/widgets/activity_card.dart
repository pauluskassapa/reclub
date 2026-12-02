import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../daniel_detail/detail_page.dart';
import '../models/activity.dart';
import '../pages/activity_summary_page.dart';

class ActivityCard extends StatelessWidget {
  const ActivityCard({
    super.key,
    required this.activity,
    this.distanceKm,
    this.onJoin,
  });

  final Activity activity;
  final double? distanceKm;
  final VoidCallback? onJoin;

  @override
  Widget build(BuildContext context) {
    final bool hasDetail =
        activity.title == 'Fun Futsal Bareng' ||
        activity.title == 'Basket Sore';

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: Material(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => hasDetail
                    ? DetailPage(activity: activity)
                    : ActivitySummaryPage(activity: activity, onJoin: onJoin),
              ),
            );
          },
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(14),
                  child: activity.imageUrl == null
                      ? Image.asset(
                          activity.imagePath,
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                        )
                      : Image.network(
                          activity.imageUrl!,
                          width: 76,
                          height: 76,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Image.asset(
                            activity.imagePath,
                            width: 76,
                            height: 76,
                            fit: BoxFit.cover,
                          ),
                        ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        activity.title,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        activity.category,
                        style: const TextStyle(color: AppColors.mutedText),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 6,
                        runSpacing: 4,
                        children: [
                          _InfoBadge(
                            icon: activity.eventType == ActivityEventType.public
                                ? Icons.public_outlined
                                : Icons.groups_outlined,
                            label:
                                activity.eventType == ActivityEventType.public
                                ? 'Publik'
                                : 'Khusus klub',
                          ),
                          _InfoBadge(
                            icon: Icons.payments_outlined,
                            label: _feeLabel(activity.fee),
                          ),
                          if (activity.startsAt != null)
                            _InfoBadge(
                              icon: Icons.schedule_outlined,
                              label: _timeLabel(
                                activity.startsAt!,
                                activity.endsAt,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '${activity.location} · ${activity.schedule}',
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 5),
                      if (activity.capacity > 0)
                        Row(
                          children: [
                            const Icon(
                              Icons.people_alt_outlined,
                              color: AppColors.primary,
                              size: 15,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '${activity.participants}/${activity.capacity} peserta · ${activity.capacity - activity.participants} slot',
                              style: const TextStyle(
                                color: AppColors.mutedText,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      if (distanceKm != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          '${distanceKm!.toStringAsFixed(1)} km dari area pilihan',
                          style: const TextStyle(
                            color: AppColors.mutedText,
                            fontSize: 11,
                          ),
                        ),
                      ],
                      if (onJoin != null) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          height: 32,
                          child: OutlinedButton(
                            onPressed: onJoin,
                            child: const Text('Ikut kegiatan'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.primary,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  const _InfoBadge({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12, color: AppColors.primary),
          const SizedBox(width: 3),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.primary,
              fontSize: 10,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

String _feeLabel(int fee) {
  if (fee <= 0) return 'Gratis';
  final digits = fee.toString();
  final groups = <String>[];
  for (var end = digits.length; end > 0; end -= 3) {
    final start = end - 3 < 0 ? 0 : end - 3;
    groups.insert(0, digits.substring(start, end));
  }
  return 'Rp ${groups.join('.')}';
}

String _timeLabel(DateTime startsAt, DateTime? endsAt) {
  String format(DateTime time) =>
      '${time.hour.toString().padLeft(2, '0')}.${time.minute.toString().padLeft(2, '0')}';
  final end = endsAt == null ? '' : '–${format(endsAt)}';
  return '${format(startsAt)}$end WIB';
}
