import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:geolocator/geolocator.dart';

import '../../../core/theme/app_colors.dart';
import '../models/managed_event.dart';
import '../models/managed_community.dart';
import '../services/event_service.dart';
import '../services/community_service.dart';
import '../widgets/event_category_selector.dart';
import '../widgets/event_date_picker.dart';
import '../widgets/event_description_field.dart';
import '../widgets/event_form_header.dart';
import '../widgets/event_location_field.dart';
import '../widgets/event_name_field.dart';
import '../widgets/event_submit_button.dart';
import '../widgets/event_capacity_field.dart';
import '../widgets/event_price_field.dart';
import '../widgets/event_image_picker.dart';
import '../widgets/managed_event_card.dart';

class ManageEventPage extends StatefulWidget {
  const ManageEventPage({
    super.key,
    this.onEventsChanged,
    this.initialEvents = const [],
    this.initialEventType,
    this.initialCommunityId,
  });

  final ValueChanged<List<ManagedEvent>>? onEventsChanged;
  final List<ManagedEvent> initialEvents;

  final String? initialEventType;
  final String? initialCommunityId;

  @override
  State<ManageEventPage> createState() => _ManageEventPageState();
}

class _ManageEventPageState extends State<ManageEventPage> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _descriptionController =
      TextEditingController();
  final TextEditingController _locationController =
      TextEditingController();
  final TextEditingController _capacityController =
      TextEditingController();
  final TextEditingController _priceController =
      TextEditingController(text: '0');

  final List<ManagedEvent> _events = [];

  List<ManagedCommunity> _managedCommunities = [];

  DateTime? _selectedDateTime;

  int? _startHour;
  int? _startMinute;
  int? _endHour;
  int? _endMinute;

  String _selectedCategory = 'Sepak bola';
  String _eventType = 'public';
  String? _selectedCommunityId;

  XFile? _selectedImage;
  String? _existingImagePath;

  double? _latitude;
  double? _longitude;

  ManagedEvent? _editingEvent;

  bool _isLoading = true;
  bool _isSubmitting = false;

  String get _initialEventType {
    return widget.initialEventType == 'community' ? 'community' : 'public';
  }

  String? get _initialCommunityId {
    if (_initialEventType != 'community') {
      return null;
    }

    final communityId = widget.initialCommunityId;

    if (communityId == null) {
      return null;
    }

    final communityExists = _managedCommunities.any(
      (community) => community.id == communityId,
    );
    return communityExists ? communityId : null;
  }

  @override
  void initState() {
    super.initState();
    _events.addAll(widget.initialEvents);
    _eventType = _initialEventType;
    _selectedCommunityId = widget.initialCommunityId;
    _loadData();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    _locationController.dispose();
    _capacityController.dispose();
    _priceController.dispose();
    super.dispose();
  }

  Future<void> _loadData() async {
    setState(() => _isLoading = true);

    try {
      final results = await Future.wait([
        EventService.instance.fetchMyEvents(),
        CommunityService.instance.fetchMyManagedCommunities(),
      ]);

      final events = results[0] as List<ManagedEvent>;
      final communities = results[1] as List<ManagedCommunity>;

      if (!mounted) return;

      setState(() {
        _events
          ..clear()
          ..addAll(events);

        _managedCommunities = communities;
        _selectedCommunityId = _initialCommunityId;
        _isLoading = false;
      });

      widget.onEventsChanged?.call(List.unmodifiable(_events));
    } catch (error) {
      if (!mounted) return;

      setState(() => _isLoading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Gagal mengambil data: ${error.toString()}',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _submitEvent() async {
    if (_isSubmitting) return;

    if (!_formKey.currentState!.validate()) {
      return;
    }

    if (_selectedDateTime == null) {
      _showMessage('Silakan pilih tanggal kegiatan.');
      return;
    }

    if (_startHour == null ||
        _startMinute == null ||
        _endHour == null ||
        _endMinute == null) {
      _showMessage(
        'Silakan pilih jam mulai dan jam selesai.',
      );
      return;
    }

    final startTimeInMinutes = (_startHour! * 60) + _startMinute!;

    final endTimeInMinutes = (_endHour! * 60) + _endMinute!;

    if (endTimeInMinutes <= startTimeInMinutes) {
      _showMessage('Jam selesai harus lebih besar dari jam mulai.');
      return;
    }

    if (_eventType == 'community' &&
        _selectedCommunityId == null) {
      _showMessage('Silakan pilih komunitas terlebih dahulu.');
      return;
    }

    final capacity = int.parse(_capacityController.text);
    final price = double.parse(_priceController.text);

    if (_editingEvent != null &&
        capacity < _editingEvent!.currentParticipants) {
      _showMessage(
        'Kapasitas tidak boleh lebih kecil dari jumlah peserta saat ini.',
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      String? imagePath = _existingImagePath;

      if (_selectedImage != null) {
        imagePath = await EventService.instance.uploadEventImage(
          _selectedImage!,
        );
      }

      if (_editingEvent == null) {
        final event = await EventService.instance.createEvent(
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          category: _selectedCategory,
          date: _selectedDateTime!,
          startHour: _startHour!,
          startMinute: _startMinute!,
          endHour: _endHour!,
          endMinute: _endMinute!,
          location: _locationController.text.trim(),
          capacity: capacity,
          price: price,
          eventType: _eventType,
          communityId: _eventType == 'community'
              ? _selectedCommunityId
              : null,
          imagePath: imagePath,
          latitude: _latitude,
          longitude: _longitude,
        );

        if (!mounted) return;

        setState(() {
          _events.insert(0, event);
        });
      } else {
        final event = _editingEvent!;

        await EventService.instance.updateEvent(
          eventId: event.id,
          changes: {
            'name': _nameController.text.trim(),
            'description': _descriptionController.text.trim(),
            'category': _selectedCategory,
            'event_date':
                '${_selectedDateTime!.year}-'
                '${_selectedDateTime!.month.toString().padLeft(2, '0')}-'
                '${_selectedDateTime!.day.toString().padLeft(2, '0')}',
            'start_hour': _startHour,
            'start_minute': _startMinute,
            'end_hour': _endHour,
            'end_minute': _endMinute,
            'location': _locationController.text.trim(),
            'capacity': capacity,
            'price': price,
            'image_path': imagePath,
            'latitude': _latitude,
            'longitude': _longitude,
          },
        );

        if (!mounted) return;

        final updatedEvent = ManagedEvent(
          id: event.id,
          name: _nameController.text.trim(),
          description: _descriptionController.text.trim(),
          dateTime: _selectedDateTime!,
          startHour: _startHour!,
          startMinute: _startMinute!,
          endHour: _endHour!,
          endMinute: _endMinute!,
          location: _locationController.text.trim(),
          category: _selectedCategory,
          capacity: capacity,
          currentParticipants: event.currentParticipants,
          price: price,
          eventType: event.eventType,
          hostUserId: event.hostUserId,
          communityId: event.communityId,
          imagePath: imagePath,
          latitude: _latitude,
          longitude: _longitude,
        );

        setState(() {
          final index = _events.indexWhere(
            (item) => item.id == event.id,
          );

          if (index != -1) {
            _events[index] = updatedEvent;
          }
        });
      }

      if (!mounted) return;

      final wasEditing = _editingEvent != null;

      widget.onEventsChanged?.call(List.unmodifiable(_events));

      _resetForm();

      _showMessage(
        wasEditing
            ? 'Kegiatan berhasil diperbarui.'
            : 'Kegiatan berhasil dibuat.',
      );
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        'Gagal menyimpan kegiatan: ${error.toString()}',
      );
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  void _resetForm() {
    _nameController.clear();
    _descriptionController.clear();
    _locationController.clear();
    _capacityController.clear();
    _priceController.text = '0';

    setState(() {
      _selectedDateTime = null;

      _startHour = null;
      _startMinute = null;

      _endHour = null;
      _endMinute = null;

      _selectedCategory = 'Sepak bola';

      _eventType = _initialEventType;
      _selectedCommunityId = _initialCommunityId;

      _selectedImage = null;
      _existingImagePath = null;

      _latitude = null;
      _longitude = null;

      _editingEvent = null;
    });
  }

  void _editEvent(ManagedEvent event) {
    _nameController.text = event.name;
    _descriptionController.text = event.description;
    _locationController.text = event.location;
    _capacityController.text = event.capacity.toString();
    _priceController.text = event.price.toStringAsFixed(0);

    setState(() {
      _selectedDateTime = event.dateTime;

      _startHour = event.startHour;
      _startMinute = event.startMinute;

      _endHour = event.endHour;
      _endMinute = event.endMinute;

      _selectedCategory = event.category;
      _eventType = event.eventType;
      _selectedCommunityId = event.communityId;

      _existingImagePath = event.imagePath;

      _latitude = event.latitude;
      _longitude = event.longitude;

      _selectedImage = null;
      _editingEvent = event;
    });

    _showMessage('Silakan ubah informasi kegiatan.');
  }

  Future<void> _deleteEvent(ManagedEvent event) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Hapus Kegiatan'),
          content: const Text(
            'Apakah kamu yakin ingin menghapus kegiatan ini?',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Batal'),
            ),
            TextButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text(
                'Hapus',
                style: TextStyle(color: Colors.red),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    try {
      await EventService.instance.deleteEvent(event.id);

      if (!mounted) return;

      setState(() {
        _events.removeWhere((item) => item.id == event.id);
      });

      if (_editingEvent?.id == event.id) {
        _resetForm();
      }

      widget.onEventsChanged?.call(List.unmodifiable(_events));

      _showMessage('Kegiatan berhasil dihapus.');
    } catch (error) {
      if (!mounted) return;

      _showMessage(
        'Gagal menghapus kegiatan: ${error.toString()}',
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _selectEventHour({
    required bool isStart,
  }) async {
    final selectedHour = isStart ? _startHour : _endHour;
    final selectedMinute = isStart ? _startMinute : _endMinute;

    final initialTime = TimeOfDay(
      hour: selectedHour ?? (isStart ? 8 : 10),
      minute: selectedMinute ?? 0,
    );

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: initialTime,
      helpText: isStart ? 'Pilih Jam Mulai' : 'Pilih Jam Selesai',
      cancelText: 'Batal',
      confirmText: 'Simpan',
    );

    if (pickedTime == null || !mounted) return;

    setState(() {
      if (isStart) {
        _startHour = pickedTime.hour;
        _startMinute = pickedTime.minute;
      } else {
        _endHour = pickedTime.hour;
        _endMinute = pickedTime.minute;
      }
    });
  }

  Widget _buildEventTimePicker() {
    String formatTime(int? hour, int? minute) {
      if (hour == null || minute == null) {
        return 'Pilih jam';
      }

      return '${hour.toString().padLeft(2, '0')}:'
          '${minute.toString().padLeft(2, '0')}';
    }

    Widget buildTimeButton({
      required String title,
      required int? hour,
      required int? minute,
      required bool isStart,
    }) {
      return Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                color: AppColors.text,
                fontWeight: FontWeight.bold,
                fontSize: 13,
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              borderRadius: BorderRadius.circular(14),
              onTap: () => _selectEventHour(isStart: isStart),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 16,
                ),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    const Icon(
                      Icons.access_time,
                      color: AppColors.primary,
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        formatTime(hour, minute),
                        style: TextStyle(
                          color: hour == null
                              ? AppColors.mutedText
                              : AppColors.text,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Jam Kegiatan',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            buildTimeButton(
              title: 'Jam Mulai',
              hour: _startHour,
              minute: _startMinute,
              isStart: true,
            ),
            const SizedBox(width: 12),
            buildTimeButton(
              title: 'Jam Selesai',
              hour: _endHour,
              minute: _endMinute,
              isStart: false,
            ),
          ],
        ),
      ],
    );
  }

  void _onGpsLocationSelected(Position position) {
    setState(() {
      _latitude = position.latitude;
      _longitude = position.longitude;

      _locationController.text =
          'Lokasi GPS (${position.latitude.toStringAsFixed(6)}, '
          '${position.longitude.toStringAsFixed(6)})';
    });
  }

  Widget _buildEventTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Jenis Kegiatan',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            ChoiceChip(
              label: const Text('Publik'),
              selected: _eventType == 'public',
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              labelStyle: TextStyle(
                color: _eventType == 'public'
                    ? Colors.white
                    : AppColors.text,
                fontWeight: FontWeight.w600,
              ),
              onSelected: _editingEvent == null
                  ? (_) {
                      setState(() {
                        _eventType = 'public';
                        _selectedCommunityId = null;
                      });
                    }
                  : null,
            ),
            ChoiceChip(
              label: const Text('Komunitas'),
              selected: _eventType == 'community',
              selectedColor: AppColors.primary,
              backgroundColor: AppColors.surface,
              labelStyle: TextStyle(
                color: _eventType == 'community'
                    ? Colors.white
                    : AppColors.text,
                fontWeight: FontWeight.w600,
              ),
              onSelected: _editingEvent == null
                  ? (_) {
                      setState(() {
                        _eventType = 'community';
                      });
                    }
                  : null,
            ),
          ],
        ),
        const SizedBox(height: 6),
        Text(
          _eventType == 'public'
              ? 'Kegiatan dapat dibuat tanpa harus memiliki komunitas.'
              : 'Hanya pengurus komunitas yang dapat membuat kegiatan.',
          style: const TextStyle(
            color: AppColors.mutedText,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildCommunitySelector() {
    if (_eventType != 'community') {
      return const SizedBox.shrink();
    }

    if (_managedCommunities.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Text(
          'Kamu belum memiliki komunitas.',
          style: TextStyle(
            color: AppColors.mutedText,
            fontSize: 13,
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Pilih Komunitas',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          initialValue: _selectedCommunityId,
          isExpanded: true,
          decoration: InputDecoration(
            prefixIcon: const Icon(
              Icons.groups_outlined,
              color: AppColors.primary,
            ),
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
          hint: const Text('Pilih komunitas'),
          items: _managedCommunities.map((community) {
            return DropdownMenuItem(
              value: community.id,
              child: Text(
                community.name,
                overflow: TextOverflow.ellipsis,
              ),
            );
          }).toList(),
          onChanged: _editingEvent == null
              ? (value) {
                  setState(() {
                    _selectedCommunityId = value;
                  });
                }
              : null,
          validator: (value) {
            if (_eventType == 'community' && value == null) {
              return 'Masuk komunitas terlebih dahulu.';
            }

            return null;
          },
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Kelola Kegiatan',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
          ),
        ),
        backgroundColor: AppColors.background,
        elevation: 0,
        iconTheme: const IconThemeData(color: AppColors.text),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.only(bottom: 30),
          children: [
            const EventFormHeader(),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      EventNameField(
                        controller: _nameController,
                      ),
                      const SizedBox(height: 18),
                      EventDescriptionField(
                        controller: _descriptionController,
                      ),
                      const SizedBox(height: 18),
                      EventCategorySelector(
                        selectedCategory: _selectedCategory,
                        onCategorySelected: (category) {
                          setState(() {
                            _selectedCategory = category;
                          });
                        },
                      ),
                      const SizedBox(height: 18),
                      _buildEventTypeSelector(),
                      if (_eventType == 'community') ...[
                        const SizedBox(height: 18),
                        _buildCommunitySelector(),
                      ],
                      const SizedBox(height: 18),
                      EventDatePicker(
                        selectedDateTime: _selectedDateTime,
                        onDateTimeSelected: (dateTime) {
                          setState(() {
                            _selectedDateTime = dateTime;
                          });
                        },
                      ),
                      const SizedBox(height: 18),
                      _buildEventTimePicker(),
                      const SizedBox(height: 18),
                      EventCapacityField(
                        controller: _capacityController,
                      ),
                      const SizedBox(height: 18),
                      EventPriceField(
                        controller: _priceController,
                      ),
                      const SizedBox(height: 18),
                      EventImagePicker(
                        selectedImage: _selectedImage,
                        onImageSelected: (image) {
                          setState(() {
                            _selectedImage = image;
                          });
                        },
                      ),
                      if (_existingImagePath != null &&
                          _selectedImage == null) ...[
                        const SizedBox(height: 8),
                        TextButton.icon(
                          onPressed: () {
                            setState(() {
                              _existingImagePath = null;
                            });
                          },
                          icon: const Icon(Icons.delete_outline),
                          label: const Text(
                            'Hapus gambar sebelumnya',
                          ),
                          style: TextButton.styleFrom(
                            foregroundColor: Colors.red,
                          ),
                        ),
                      ],
                      const SizedBox(height: 18),
                      EventLocationField(
                        controller: _locationController,
                        onLocationSelected: _onGpsLocationSelected,
                      ),
                      const SizedBox(height: 24),
                      EventSubmitButton(
                        onPressed: _submitEvent,
                        isEditing: _editingEvent != null,
                      ),
                      if (_isSubmitting) ...[
                        const SizedBox(height: 12),
                        const Center(
                          child: CircularProgressIndicator(),
                        ),
                      ],
                      if (_editingEvent != null) ...[
                        const SizedBox(height: 8),
                        SizedBox(
                          width: double.infinity,
                          child: TextButton(
                            onPressed: _isSubmitting
                                ? null
                                : _resetForm,
                            child: const Text(
                              'Batal Mengedit',
                              style: TextStyle(
                                color: AppColors.mutedText,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 28),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  const Expanded(
                    child: Text(
                      'Kegiatan Saya',
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.secondary.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '${_events.length} kegiatan',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(30),
                child: Center(
                  child: CircularProgressIndicator(),
                ),
              )
            else if (_events.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 20,
                ),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.surface,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: const Column(
                    children: [
                      Icon(
                        Icons.event_note_outlined,
                        size: 48,
                        color: AppColors.mutedText,
                      ),
                      SizedBox(height: 12),
                      Text(
                        'Belum Ada Kegiatan',
                        style: TextStyle(
                          color: AppColors.text,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Kegiatan yang kamu buat akan muncul di sini.',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: AppColors.mutedText,
                        ),
                      ),
                    ],
                  ),
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Column(
                  children: _events.map((event) {
                    return ManagedEventCard(
                      event: event,
                      onEdit: () => _editEvent(event),
                      onDelete: () => _deleteEvent(event),
                    );
                  }).toList(),
                ),
              ),
          ],
        ),
      ),
    );
  }
}