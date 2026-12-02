import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../models/managed_event.dart';
import '../services/event_service.dart';

class ManagedEventCard extends StatelessWidget {
  const ManagedEventCard({
    super.key,
    required this.event,
    required this.onEdit,
    required this.onDelete,
  });

  final ManagedEvent event;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  String _formatDate(DateTime dateTime) {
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

    return '${dateTime.day} ${months[dateTime.month - 1]} '
        '${dateTime.year}';
  }

  String _formatTime(int hour, int minute) {
    return '${hour.toString().padLeft(2, '0')}:'
        '${minute.toString().padLeft(2, '0')}';
  }

  String _formatPrice(double price) {
    if (price == 0) return 'Gratis';

    final value = price.toStringAsFixed(0);
    final formatted = value.replaceAllMapped(
      RegExp(r'\B(?=(\d{3})+(?!\d))'),
      (match) => '.',
    );

    return 'Rp $formatted';
  }

  @override
  Widget build(BuildContext context) {
    final imageUrl = EventService.instance.getPublicImageUrl(
      event.imagePath,
    );

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (imageUrl.isNotEmpty)
            Image.network(
              imageUrl,
              width: double.infinity,
              height: 170,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) {
                return Container(
                  height: 130,
                  width: double.infinity,
                  color: AppColors.background,
                  child: const Icon(
                    Icons.image_not_supported_outlined,
                    color: AppColors.mutedText,
                    size: 42,
                  ),
                );
              },
            )
          else
            Container(
              height: 130,
              width: double.infinity,
              color: AppColors.background,
              child: const Icon(
                Icons.image_outlined,
                color: AppColors.mutedText,
                size: 42,
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        event.name,
                        style: const TextStyle(
                          color: AppColors.text,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    PopupMenuButton<String>(
                      icon: const Icon(
                        Icons.more_vert,
                        color: AppColors.mutedText,
                      ),
                      onSelected: (value) {
                        if (value == 'edit') {
                          onEdit();
                        } else if (value == 'delete') {
                          onDelete();
                        }
                      },
                      itemBuilder: (context) => const [
                        PopupMenuItem(
                          value: 'edit',
                          child: Row(
                            children: [
                              Icon(Icons.edit_outlined, size: 18),
                              SizedBox(width: 8),
                              Text('Edit kegiatan'),
                            ],
                          ),
                        ),
                        PopupMenuItem(
                          value: 'delete',
                          child: Row(
                            children: [
                              Icon(
                                Icons.delete_outline,
                                color: Colors.red,
                                size: 18,
                              ),
                              SizedBox(width: 8),
                              Text('Hapus kegiatan'),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    _buildTag(event.category),
                    _buildTag(
                      event.isCommunityEvent ? 'Komunitas' : 'Publik',
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  event.description,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.mutedText,
                    height: 1.4,
                  ),
                ),
                const SizedBox(height: 14),
                _buildInfoRow(
                  Icons.calendar_month_outlined,
                  _formatDate(event.dateTime),
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.access_time_outlined,
                  '${_formatTime(event.startHour, event.startMinute)} - '
                  '${_formatTime(event.endHour, event.endMinute)}',
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.location_on_outlined,
                  event.location,
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.groups_outlined,
                  '${event.currentParticipants}/${event.capacity} peserta',
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.payments_outlined,
                  _formatPrice(event.price),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTag(String label) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 4,
      ),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          icon,
          size: 17,
          color: AppColors.primary,
        ),
        const SizedBox(width: 7),
        Expanded(
          child: Text(
            value,
            style: const TextStyle(
              color: AppColors.text,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }
}