import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';
import 'models/registration_option.dart';
import 'widgets/confirmation_button.dart';
import 'widgets/location_selector.dart';
import 'widgets/participant_form.dart';
import 'widgets/payment_section.dart';
import 'widgets/registration_summary.dart';
import 'widgets/schedule_selector.dart';

class RegistrationPage extends StatefulWidget {
  const RegistrationPage({
    super.key,
    this.activityName = 'Latihan voli santai',
    this.hostName = 'Jakarta Volley Community',
    this.fee = 0,
    this.activitySchedule,
    this.activityLocation,
    this.eventType = 'public',
    this.isCommunityMember,
    this.participantName = '',
    this.participantEmail = '',
    this.participantPhone = '',
  });

  final String activityName;
  final String hostName;
  final int fee;
  final String? activitySchedule;
  final String? activityLocation;
  final String eventType;
  final bool? isCommunityMember;
  final String participantName;
  final String participantEmail;
  final String participantPhone;

  @override
  State<RegistrationPage> createState() => _RegistrationPageState();
}

class _RegistrationPageState extends State<RegistrationPage> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  int _selectedSchedule = 0;
  int _selectedLocation = 0;
  late final List<RegistrationSchedule> _schedules;
  late final List<RegistrationLocation> _locations;

  RegistrationSchedule get _schedule => _schedules[_selectedSchedule];
  RegistrationLocation get _location => _locations[_selectedLocation];

  @override
  void initState() {
    super.initState();
    _schedules = [
      RegistrationSchedule(
        title: 'Jadwal kegiatan',
        date: _valueOrDefault(widget.activitySchedule, 'Jadwal menyusul'),
        time: '',
      ),
    ];
    _locations = [
      RegistrationLocation(
        name: _valueOrDefault(widget.activityLocation, 'Lokasi menyusul'),
        address: widget.hostName,
      ),
    ];
    _nameController = TextEditingController(text: widget.participantName);
    _emailController = TextEditingController(text: widget.participantEmail);
    _phoneController = TextEditingController(text: widget.participantPhone);
    _nameController.addListener(_refreshSummary);
    _emailController.addListener(_refreshSummary);
    _phoneController.addListener(_refreshSummary);
  }

  @override
  void dispose() {
    _nameController.removeListener(_refreshSummary);
    _emailController.removeListener(_refreshSummary);
    _phoneController.removeListener(_refreshSummary);
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  void _refreshSummary() => setState(() {});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          tooltip: 'Kembali',
          onPressed: () => Navigator.of(context).maybePop(),
          icon: const Icon(Icons.arrow_back, color: AppColors.text),
        ),
        title: const Text(
          'Daftar kegiatan',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
            fontSize: 18,
          ),
        ),
        centerTitle: false,
      ),
      body: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          children: [
            _ActivityIntro(
              activityName: widget.activityName,
              hostName: widget.hostName,
            ),
            const SizedBox(height: 16),
            _EventTypeNotice(
              eventType: widget.eventType,
              isCommunityMember: widget.isCommunityMember,
            ),
            const SizedBox(height: 12),
            ParticipantForm(
              nameController: _nameController,
              emailController: _emailController,
              phoneController: _phoneController,
            ),
            const SizedBox(height: 12),
            ScheduleSelector(
              schedules: _schedules,
              selectedIndex: _selectedSchedule,
              onSelected: (index) => setState(() => _selectedSchedule = index),
            ),
            const SizedBox(height: 12),
            LocationSelector(
              locations: _locations,
              selectedIndex: _selectedLocation,
              onSelected: (index) => setState(() => _selectedLocation = index),
            ),
            const SizedBox(height: 12),
            PaymentSection(fee: widget.fee),
            const SizedBox(height: 12),
            RegistrationSummary(
              name: _valueOrDash(_nameController.text),
              email: _valueOrDash(_emailController.text),
              phone: _valueOrDash(_phoneController.text),
              schedule: _schedule,
              location: _location,
              fee: widget.fee,
            ),
            const SizedBox(height: 16),
            ConfirmationButton(onPressed: _confirmRegistration),
          ],
        ),
      ),
    );
  }

  String _valueOrDash(String value) =>
      value.trim().isEmpty ? '—' : value.trim();

  String _valueOrDefault(String? value, String fallback) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? fallback : trimmed;
  }

  void _confirmRegistration() {
    if (!_formKey.currentState!.validate()) return;
    if (widget.eventType == 'community' && widget.isCommunityMember != true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Kegiatan ini khusus anggota klub. Status anggota belum aktif.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    FocusScope.of(context).unfocus();
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        icon: const Icon(
          Icons.check_circle,
          color: AppColors.primary,
          size: 40,
        ),
        title: const Text('Pendaftaran berhasil'),
        content: Text(
          '${_nameController.text.trim()}, kamu terdaftar untuk ${widget.activityName} pada ${_schedule.label}.',
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              Navigator.of(context).maybePop();
            },
            child: const Text('Selesai'),
          ),
        ],
      ),
    );
  }
}

class _EventTypeNotice extends StatelessWidget {
  const _EventTypeNotice({
    required this.eventType,
    required this.isCommunityMember,
  });

  final String eventType;
  final bool? isCommunityMember;

  @override
  Widget build(BuildContext context) {
    final isCommunity = eventType == 'community';
    final text = isCommunity
        ? isCommunityMember == true
              ? 'Kegiatan khusus anggota klub'
              : 'Kegiatan khusus anggota klub. Gabung klub terlebih dahulu.'
        : 'Kegiatan terbuka untuk umum';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: isCommunity
            ? const Color(0xFFFFF8E6)
            : AppColors.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(
            isCommunity ? Icons.groups_outlined : Icons.public_outlined,
            color: isCommunity ? const Color(0xFFB7791F) : AppColors.primary,
          ),
          const SizedBox(width: 10),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}

class _ActivityIntro extends StatelessWidget {
  const _ActivityIntro({required this.activityName, required this.hostName});

  final String activityName;
  final String hostName;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.primary, AppColors.secondary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.2),
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Icon(Icons.sports_volleyball, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  activityName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Diselenggarakan oleh $hostName',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.9),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
