import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../models/activity.dart';

class ActivitySummaryPage extends StatelessWidget {
  const ActivitySummaryPage({super.key, required this.activity, this.onJoin});
  final Activity activity;
  final VoidCallback? onJoin;

  Future<void> _openRoute(BuildContext context) async {
    final destination = activity.latitude != null && activity.longitude != null
        ? '${activity.latitude!.toStringAsFixed(6)},${activity.longitude!.toStringAsFixed(6)}'
        : activity.location;
    final uri = Uri.https('www.google.com', '/maps/dir/', {
      'api': '1',
      'destination': destination,
      'travelmode': 'driving',
    });
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Google Maps tidak dapat dibuka.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(activity.title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: activity.imageUrl == null
                ? Image.asset(
                    activity.imagePath,
                    height: 210,
                    fit: BoxFit.cover,
                  )
                : Image.network(
                    activity.imageUrl!,
                    height: 210,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (_, _, _) => Image.asset(
                      activity.imagePath,
                      height: 210,
                      fit: BoxFit.cover,
                    ),
                  ),
          ),
          const SizedBox(height: 20),
          Text(
            activity.title,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          ListTile(
            leading: const Icon(Icons.sports),
            title: Text(activity.category),
          ),
          ListTile(
            leading: const Icon(Icons.location_on_outlined),
            title: Text(activity.location),
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: OutlinedButton.icon(
              onPressed: () => _openRoute(context),
              icon: const Icon(Icons.directions_rounded),
              label: const Text('Buka rute di Google Maps'),
            ),
          ),
          ListTile(
            leading: const Icon(Icons.schedule),
            title: Text(activity.schedule),
          ),
          if (activity.capacity > 0)
            ListTile(
              leading: const Icon(Icons.people_outline),
              title: Text(
                '${activity.participants} dari ${activity.capacity} peserta',
              ),
            ),
          const SizedBox(height: 12),
          if (onJoin == null)
            const Text('Informasi kegiatan. Pendaftaran belum tersedia.')
          else
            FilledButton.icon(
              onPressed: onJoin,
              icon: const Icon(Icons.how_to_reg_outlined),
              label: const Text('Ikut kegiatan'),
            ),
        ],
      ),
    );
  }
}
