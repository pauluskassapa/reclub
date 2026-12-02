import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/theme/app_colors.dart';
import '../services/community_service.dart';

class ManageCommunityPage extends StatefulWidget {
  const ManageCommunityPage({super.key});

  @override
  State<ManageCommunityPage> createState() => _ManageCommunityPageState();
}

class _ManageCommunityPageState extends State<ManageCommunityPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _locationController = TextEditingController();

  static const _categories = [
    'Sepak bola',
    'Futsal',
    'Badminton',
    'Basket',
    'Voli',
    'Lari',
    'Tenis',
    'Renang',
  ];

  String _category = _categories.first;
  double? _latitude;
  double? _longitude;
  bool _isSaving = false;
  bool _isFindingLocation = false;

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    super.dispose();
  }

  Future<void> _useCurrentLocation() async {
    setState(() => _isFindingLocation = true);

    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        throw Exception('Aktifkan GPS perangkat terlebih dahulu.');
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Izin lokasi belum diberikan.');
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.medium,
        ),
      );

      if (!mounted) return;
      setState(() {
        _latitude = position.latitude;
        _longitude = position.longitude;
      });
      _showMessage('Koordinat lokasi berhasil digunakan.');
    } catch (error) {
      if (mounted) _showMessage(error.toString());
    } finally {
      if (mounted) setState(() => _isFindingLocation = false);
    }
  }

  Future<void> _createCommunity() async {
    if (_isSaving || !_formKey.currentState!.validate()) return;

    setState(() => _isSaving = true);
    try {
      final community = await CommunityService.instance.createCommunity(
        name: _nameController.text,
        category: _category,
        description: _descriptionController.text,
        location: _locationController.text,
        latitude: _latitude,
        longitude: _longitude,
      );

      if (!mounted) return;
      Navigator.of(context).pop(community);
    } catch (error) {
      if (mounted) _showMessage('Gagal membuat klub: $error');
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Buat klub'),
        backgroundColor: AppColors.background,
        foregroundColor: AppColors.text,
        elevation: 0,
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: ListView(
            padding: const EdgeInsets.all(24),
            children: [
              Text(
                'Bangun komunitas olahragamu',
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: AppColors.text,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Isi informasi dasar klub agar dapat ditemukan anggota lain.',
                style: TextStyle(color: AppColors.mutedText),
              ),
              const SizedBox(height: 28),
              TextFormField(
                controller: _nameController,
                decoration: const InputDecoration(
                  labelText: 'Nama klub',
                  prefixIcon: Icon(Icons.groups_outlined),
                ),
                validator: (value) => value == null || value.trim().length < 3
                    ? 'Nama klub minimal 3 karakter.'
                    : null,
              ),
              const SizedBox(height: 18),
              DropdownButtonFormField<String>(
                initialValue: _category,
                decoration: const InputDecoration(
                  labelText: 'Olahraga utama',
                  prefixIcon: Icon(Icons.sports_outlined),
                ),
                items: _categories
                    .map(
                      (category) => DropdownMenuItem(
                        value: category,
                        child: Text(category),
                      ),
                    )
                    .toList(),
                onChanged: (value) => setState(() => _category = value!),
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _descriptionController,
                minLines: 3,
                maxLines: 5,
                decoration: const InputDecoration(
                  labelText: 'Deskripsi klub',
                  alignLabelWithHint: true,
                  prefixIcon: Padding(
                    padding: EdgeInsets.only(bottom: 72),
                    child: Icon(Icons.subject_outlined),
                  ),
                ),
                validator: (value) => value == null || value.trim().length < 10
                    ? 'Deskripsi minimal 10 karakter.'
                    : null,
              ),
              const SizedBox(height: 18),
              TextFormField(
                controller: _locationController,
                decoration: const InputDecoration(
                  labelText: 'Lokasi homebase',
                  hintText: 'Contoh: GOR Tanah Abang, Jakarta',
                  prefixIcon: Icon(Icons.location_on_outlined),
                ),
                validator: (value) => value == null || value.trim().isEmpty
                    ? 'Lokasi klub wajib diisi.'
                    : null,
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _isFindingLocation ? null : _useCurrentLocation,
                icon: _isFindingLocation
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.my_location_outlined),
                label: Text(
                  _latitude == null
                      ? 'Gunakan lokasi GPS'
                      : 'Lokasi GPS sudah dipilih',
                ),
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _isSaving ? null : _createCommunity,
                icon: _isSaving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.add_circle_outline),
                label: Text(_isSaving ? 'Membuat klub...' : 'Buat klub'),
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
