import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';

class EventCapacityField extends StatelessWidget {
  const EventCapacityField({
    super.key,
    required this.controller,
  });

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Maksimal Peserta',
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.bold,
            fontSize: 14,
          ),
        ),
        const SizedBox(height: 8),
        TextFormField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: InputDecoration(
            hintText: 'Contoh: 20',
            prefixIcon: const Icon(
              Icons.groups_outlined,
              color: AppColors.primary,
            ),
            suffixText: 'orang',
            filled: true,
            fillColor: AppColors.surface,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none,
            ),
          ),
          validator: (value) {
            final capacity = int.tryParse(value ?? '');

            if (capacity == null) {
              return 'Kapasitas peserta wajib diisi.';
            }

            if (capacity < 1) {
              return 'Kapasitas minimal 1 orang.';
            }

            return null;
          },
        ),
        const SizedBox(height: 5),
        const Text(
          'Kapasitas sudah termasuk pembuat kegiatan.',
          style: TextStyle(
            color: AppColors.mutedText,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}