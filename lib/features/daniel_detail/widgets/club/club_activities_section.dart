import 'package:flutter/material.dart';

import '../../../../core/theme/app_colors.dart';
import '../../../defrigo_manage_event/models/managed_event.dart';

class ClubActivitiesSection extends StatelessWidget {
  const ClubActivitiesSection({
    super.key,
    required this.clubName,
    required this.events,
    required this.isLoading,
    required this.isMember,
    required this.canCreateActivity,
    required this.onCreateActivity,
    required this.onJoinActivity,
  });

  final String clubName;
  final List<ManagedEvent> events;
  final bool isLoading;
  final bool isMember;
  final bool canCreateActivity;
  final VoidCallback onCreateActivity;
  final ValueChanged<ManagedEvent> onJoinActivity;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Kegiatan Khusus Klub',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.1),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.lock_outline_rounded,
                            size: 12,
                            color: AppColors.primary,
                          ),
                          SizedBox(width: 4),
                          Text(
                            'Internal Klub',
                            style: TextStyle(
                              color: AppColors.primary,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (canCreateActivity) ...[
                const SizedBox(width: 10),
                FilledButton.icon(
                  onPressed: onCreateActivity,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  icon: const Icon(Icons.add_rounded, size: 18),
                  label: const Text(
                    'Buat Kegiatan',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          if (isLoading)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Center(
                child: SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: AppColors.primary,
                  ),
                ),
              ),
            )
          else if (events.isEmpty)
            _EmptyClubActivitiesCard(
              clubName: clubName,
              canCreateActivity: canCreateActivity,
              onCreateActivity: onCreateActivity,
            )
          else
            Column(
              children: [
                for (final event in events)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: _ClubActivityCard(
                      event: event,
                      isMember: isMember,
                      onJoin: () => onJoinActivity(event),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

class _EmptyClubActivitiesCard extends StatelessWidget {
  const _EmptyClubActivitiesCard({
    required this.clubName,
    required this.canCreateActivity,
    required this.onCreateActivity,
  });

  final String clubName;
  final bool canCreateActivity;
  final VoidCallback onCreateActivity;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.12),
        ),
      ),
      child: Column(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(
              Icons.event_available_rounded,
              color: AppColors.secondary,
              size: 22,
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Belum ada kegiatan khusus klub',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.text,
              fontSize: 15,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Kegiatan yang dibuat di sini hanya dibagikan untuk anggota $clubName.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.mutedText,
              fontSize: 12.5,
              height: 1.4,
            ),
          ),
          if (canCreateActivity) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: onCreateActivity,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: BorderSide(
                  color: AppColors.primary.withValues(alpha: 0.4),
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              icon: const Icon(Icons.add_circle_outline_rounded, size: 18),
              label: const Text(
                'Buat Kegiatan Klub Pertama',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClubActivityCard extends StatelessWidget {
  const _ClubActivityCard({
    required this.event,
    required this.isMember,
    required this.onJoin,
  });

  final ManagedEvent event;
  final bool isMember;
  final VoidCallback onJoin;

  String _formatSchedule(ManagedEvent item) {
    const weekdays = [
      'Senin',
      'Selasa',
      'Rabu',
      'Kamis',
      'Jumat',
      'Sabtu',
      'Minggu',
    ];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'Mei',
      'Jun',
      'Jul',
      'Agu',
      'Sep',
      'Okt',
      'Nov',
      'Des',
    ];
    final dayName = weekdays[item.dateTime.weekday - 1];
    final monthName = months[item.dateTime.month - 1];
    final start =
        '${item.startHour.toString().padLeft(2, '0')}.${item.startMinute.toString().padLeft(2, '0')}';
    final end =
        '${item.endHour.toString().padLeft(2, '0')}.${item.endMinute.toString().padLeft(2, '0')}';
    return '$dayName, ${item.dateTime.day} $monthName · $start–$end WIB';
  }

  @override
  Widget build(BuildContext context) {
    final remainingSlots =
        (event.capacity - event.currentParticipants).clamp(0, event.capacity);
    final isFull = event.capacity > 0 && remainingSlots <= 0;
    final progress = event.capacity > 0
        ? (event.currentParticipants / event.capacity).clamp(0.0, 1.0)
        : 0.0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.primary.withValues(alpha: 0.12),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
            decoration: BoxDecoration(
              color: AppColors.accent.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.lock_rounded,
                  size: 12,
                  color: AppColors.secondary,
                ),
                SizedBox(width: 4),
                Text(
                  'Hanya Anggota',
                  style: TextStyle(
                    color: AppColors.secondary,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          Text(
            event.name,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 16,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_formatSchedule(event)} • ${event.location}',
            style: const TextStyle(
              color: AppColors.mutedText,
              fontSize: 12.5,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 7,
              backgroundColor: const Color(0xFFE5E7EB),
              valueColor: const AlwaysStoppedAnimation<Color>(
                AppColors.primary,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Text(
                  isFull
                      ? '${event.currentParticipants}/${event.capacity} anggota • Penuh'
                      : '${event.currentParticipants}/${event.capacity} anggota • $remainingSlots slot',
                  style: const TextStyle(
                    color: AppColors.text,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              FilledButton(
                onPressed: isFull ? null : onJoin,
                style: FilledButton.styleFrom(
                  backgroundColor:
                      isMember ? AppColors.primary : AppColors.mutedText,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 8,
                  ),
                  minimumSize: const Size(0, 36),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: Text(
                  isFull
                      ? 'Penuh'
                      : (isMember ? 'Ikut Sesi' : 'Khusus Anggota'),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
